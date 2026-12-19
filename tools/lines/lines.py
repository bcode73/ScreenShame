#!/usr/bin/env python3
"""Block screen lines: one source file, three outputs.

The source is content/block_lines.json. This tool:

  check   Validates every line and confirms the generated files are up to date.
  build   Regenerates the lines built into the app (Shared/Core/ShieldLines+BuiltIn.swift)
          and the copy doc (docs/BLOCK_SCREEN_COPY.md).
  ota     Writes the signed file the app downloads (website/lines/v1.json). Runs in the
          website workflow with the LINES_SIGNING_KEY secret. Needs openssl 3.
  keygen  Makes a new signing key pair. Only for replacing the key: the app only trusts the
          public key it was built with, so a new key needs an app update.

To change a line: edit content/block_lines.json, raise "revision" by 1, run
`python3 tools/lines/lines.py build`, then commit. Phones pick up the new lines the next
time Doomroast is opened after the website deploys. Python standard library only.
"""

import argparse
import base64
import json
import re
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "content/block_lines.json"
SWIFT_OUT = ROOT / "Shared/Core/ShieldLines+BuiltIn.swift"
DOC_OUT = ROOT / "docs/BLOCK_SCREEN_COPY.md"
PUBLIC_KEY_FILE = ROOT / "tools/lines/signing_public_key.txt"
LIVE_URL = "https://doomroast.samsec-studio.com/lines/v1.json"

SCHEMA = 1
MAX_TITLE, MAX_TEXT, MAX_BUTTON = 25, 100, 20
GENERAL_TIERS = ["1", "2", "3", "4-5", "6-10", "11-20", "21-30", "31-49", "50+"]
ADULT_TIERS = GENERAL_TIERS + ["After midnight"]
STAGES = ["first", "back", "deep"]
STAGE_NAMES = {"first": "First block today", "back": "Back 2 to 10 times", "deep": "11 tries or more"}

# The app's ShieldLines.App cases, the names to test them with, and their headings in the doc.
APPS = {
    "tiktok": (["TikTok"], "TikTok"),
    "instagram": (["Instagram"], "Instagram"),
    "youtube": (["YouTube"], "YouTube"),
    "snapchat": (["Snapchat"], "Snapchat"),
    "x": (["X"], "X"),
    "reddit": (["Reddit"], "Reddit"),
    "facebook": (["Facebook"], "Facebook"),
    "streaming": (["Netflix", "Disney+", "Prime Video", "HBO Max"], "Streaming apps (Netflix, Disney+, Prime Video, Max, Hulu)"),
    "games": (["Candy Crush Saga", "Clash of Clans", "Roblox"], "Games"),
    "dating": (["Tinder", "Hinge", "Bumble"], "Dating apps (Tinder, Hinge, Bumble)"),
    "shopping": (["Amazon", "Temu", "SHEIN", "eBay"], "Shopping apps (Amazon, Temu, SHEIN, eBay)"),
}
GENERAL_NAMES = ["TikTok", "Instagram", "this app", "Duolingo"]
LONG_NAME = "YouTube Music"
COUNTS = [1, 11, 47, 120]
BANNED = re.compile(r"\b(fuck\w*|shit\w*|bitch\w*|cunt\w*|dick\w*|pussy|porn\w*|sex\w*|nude\w*)\b", re.I)
DASHES = re.compile("[\u2013\u2014]")
PLACEHOLDER = re.compile(r"\{([^}]*)\}")


def load():
    return json.loads(SOURCE.read_text(encoding="utf-8"))


def fill(text, name, count, upper):
    return text.replace("{app}", name.upper() if upper else name).replace("{count}", str(count))


def check_line(line, where, names, errors, allow_app=True):
    for key in ("title", "text", "button"):
        if not isinstance(line.get(key), str) or not line[key].strip():
            errors.append(f"{where}: missing {key}")
            return
    extra = set(line) - {"title", "text", "button", "short"}
    if extra:
        errors.append(f"{where}: unknown keys {sorted(extra)}")
    parts = [line["title"], line["text"], line["button"]] + ([line["short"]] if "short" in line else [])
    for part in parts:
        bad = [p for p in PLACEHOLDER.findall(part) if p not in ("app", "count")]
        if bad:
            errors.append(f"{where}: unknown placeholder {bad} in {part!r}")
        if not allow_app and "{app}" in part:
            errors.append(f"{where}: adult page lines must never name the site: {part!r}")
        if DASHES.search(part):
            errors.append(f"{where}: long dash in {part!r}")
        if BANNED.search(part):
            errors.append(f"{where}: not clean: {part!r}")
        if any(ord(c) < 32 for c in part) or part != part.strip():
            errors.append(f"{where}: line breaks or extra spaces in {part!r}")
    for name in names:
        for count in COUNTS:
            title = fill(line["title"], name, count, True)
            if len(title) > MAX_TITLE:
                short = fill(line.get("short", ""), name, count, True)
                if not short or len(short) > MAX_TITLE:
                    errors.append(f"{where}: title over {MAX_TITLE} with {name!r}, {count}: {title!r} (add a short title)")
            text = fill(line["text"], name, count, False)
            if len(text) > MAX_TEXT:
                errors.append(f"{where}: line over {MAX_TEXT} with {name!r}: {text!r}")
            button = fill(line["button"], name, count, False)
            if len(button) > MAX_BUTTON:
                errors.append(f"{where}: button over {MAX_BUTTON}: {button!r}")


def check_pool(pool, where, names, errors, allow_app=True):
    if not isinstance(pool, list) or len(pool) < 3:
        errors.append(f"{where}: needs at least 3 lines")
        return
    titles = [p.get("title") for p in pool]
    if len(set(titles)) != len(titles):
        errors.append(f"{where}: the same title twice")
    for i, line in enumerate(pool, 1):
        check_line(line, f"{where} #{i}", names, errors, allow_app)
        if names is GENERAL_NAMES:
            # Long app names: the title still has to fit, through the short title if needed.
            title = fill(line.get("title", ""), LONG_NAME, 47, True)
            short = fill(line.get("short", ""), LONG_NAME, 47, True)
            if len(title) > MAX_TITLE and (not short or len(short) > MAX_TITLE):
                errors.append(f"{where} #{i}: title too long for {LONG_NAME!r}: {title!r} (add a short title)")


def validate(data):
    errors = []
    if not isinstance(data.get("revision"), int) or data["revision"] < 1:
        errors.append("revision must be a whole number of 1 or more")
    tiers = [t.get("tries") for t in data.get("general", [])]
    if tiers != GENERAL_TIERS:
        errors.append(f"general tiers must be exactly {GENERAL_TIERS}, found {tiers}")
    for tier in data.get("general", []):
        check_pool(tier.get("lines"), f"general {tier.get('tries')}", GENERAL_NAMES, errors)
    apps = data.get("apps", {})
    if set(apps) != set(APPS):
        errors.append(f"apps must be exactly {sorted(APPS)}, found {sorted(apps)}")
    for key, stages in apps.items():
        if set(stages) != set(STAGES):
            errors.append(f"{key}: stages must be exactly {STAGES}")
        for stage in STAGES:
            check_pool(stages.get(stage), f"{key} {stage}", APPS.get(key, (["App"], ""))[0], errors)
    adult = [t.get("tries") for t in data.get("adultPage", [])]
    if adult != ADULT_TIERS:
        errors.append(f"adultPage tiers must be exactly {ADULT_TIERS}, found {adult}")
    for tier in data.get("adultPage", []):
        check_pool(tier.get("lines"), f"adult page {tier.get('tries')}", ["site"], errors, allow_app=False)
    return errors


# MARK: - Generated files

def swift_string(s):
    return json.dumps(s, ensure_ascii=False)


def swift_line(line):
    args = f"{swift_string(line['title'])}, {swift_string(line['text'])}, {swift_string(line['button'])}"
    if "short" in line:
        args += f", short: {swift_string(line['short'])}"
    return f"Line({args})"


def render_swift(data):
    public_key = PUBLIC_KEY_FILE.read_text().strip()
    o = []
    w = o.append
    w("// Generated by tools/lines/lines.py from content/block_lines.json. Don't edit by hand:")
    w("// change the JSON, raise its revision, then run `python3 tools/lines/lines.py build`.")
    w("")
    w("extension ShieldLines {")
    w("")
    w("    /// Downloaded lines only replace these when their revision is higher.")
    w(f"    static let builtInRevision = {data['revision']}")
    w("")
    w("    /// General lines by tries today: " + ", ".join(GENERAL_TIERS) + ".")
    w("    static let builtInGeneral: [[Line]] = [")
    for tier in data["general"]:
        w(f"        // {tier['tries']}")
        w("        [")
        for line in tier["lines"]:
            w(f"            {swift_line(line)},")
        w("        ],")
    w("    ]")
    w("")
    w("    static func builtInLines(for app: App, stage: Stage) -> [Line] {")
    w("        let set: [Stage: [Line]]")
    w("        switch app {")
    for key in APPS:
        w(f"        case .{key}: set = builtIn_{key}")
    w("        }")
    w("        return set[stage] ?? []")
    w("    }")
    for key, (_, heading) in APPS.items():
        w("")
        w(f"    /// {heading}.")
        w(f"    private static let builtIn_{key}: [Stage: [Line]] = [")
        for stage in STAGES:
            w(f"        .{stage}: [")
            for line in data["apps"][key][stage]:
                w(f"            {swift_line(line)},")
            w("        ],")
        w("    ]")
    w("}")
    w("")
    w("extension LineUpdates {")
    w("    /// Ed25519 public key (raw, base64) that downloaded lines must be signed with.")
    w("    /// The private key is the LINES_SIGNING_KEY repository secret.")
    w(f"    static let publicKeyBase64 = {swift_string(public_key)}")
    w("}")
    return "\n".join(o) + "\n"


def doc_item(line):
    s = f"- **{line['title']}** / {line['text']} / *{line['button']}*"
    if "short" in line:
        s += f" (short title: {line['short']})"
    return s


def tier_label(tries, unit):
    if tries == "After midnight":
        return "After midnight (midnight to 5am, first 10 tries)"
    named = {"1": f"1st {unit}", "2": f"2nd {unit}", "3": f"3rd {unit}"}
    if tries in named:
        return named[tries]
    return f"{tries[:-1]}+ {unit}s" if tries.endswith("+") else f"{tries} {unit}s"


def render_doc(data):
    o = []
    w = o.append
    w("# Block screen copy\n")
    w(f"Generated from `content/block_lines.json` (revision {data['revision']}) by `tools/lines/lines.py`. Don't edit this file: edit the JSON, raise its revision, then run `python3 tools/lines/lines.py build`.\n")
    w("Lines for two screens:\n")
    w("- **App blocker block screen**: shown when a blocked app is over its limit. **Built** (from build 114). The lines are built into the app, and the app also downloads newer ones from the website (see below).")
    w("- **Adult-site block page**: the 1.1 page from [ADULT_FILTER_PLAN.md](ADULT_FILTER_PLAN.md). **Not built yet.**\n")
    w("## Changing lines without an app update\n")
    w("1. Edit `content/block_lines.json` and raise `revision` by 1.")
    w("2. Run `python3 tools/lines/lines.py build`, then commit and push.")
    w("3. The website workflow signs the app blocker lines with the `LINES_SIGNING_KEY` secret and publishes them at `/lines/v1.json`.")
    w("4. Phones with build 114 or later fetch the file when Doomroast is opened (at most every 6 hours). The app checks the signature and every line, then hands the lines to the block screen. Anything that fails is ignored and the built-in lines stay.\n")
    w("Text only. Apple doesn't allow downloading code, so new features and fixes still need an app update. Never use this to show reviewers one thing and users another.\n")
    w("## Rules\n")
    w(f"- Each entry is **title / line / button**. Limits: title {MAX_TITLE} characters, line {MAX_TEXT}, button {MAX_BUTTON}. `check` tests every line with real app names and `{{count}}` up to 120.")
    w("- `{count}` is today's number of tries at blocked apps. `{app}` is the blocked app's name, uppercase in titles. Counts reset at midnight.")
    w("- Lines never claim a count for one app only, because the count covers every blocked app.")
    w("- The line moves one step with each try, so the same line never shows twice in a row.")
    w("- When a title with `{app}` or `{count}` runs over the limit, the short title shows instead.")
    w("- Clean on purpose: no swearing, no insults about looks or identity. We roast the habit, not the person. The age rating stays as it is.")
    w("- Keep other apps' names out of the App Store listing text and keywords. Screenshots may show them the way the app does, as on the block screen and in Top Offenders (decided 2026-12-19). No logos, brand colors or fonts on the block screen.\n")
    w("## App blocker: how a line is picked\n")
    w("1. **Popular apps** (the 11 sets below) use their own lines. From 11 tries on, every other screen uses the general count lines instead, so \"OPEN NUMBER 23.\" still shows up.")
    w("2. **Any other app**, first block today: the user's picked style speaks about half the time (the older style lines), the general 1st-open lines the rest.")
    w("3. **Any other app**, from the 2nd try: the general lines for that many tries.")
    w("4. Websites picked in the blocker use the same lines when the site matches a popular app (tiktok.com gets the TikTok lines). Adult sites keep their own lines and never name the site.\n")
    w("## App blocker: popular apps\n")
    for key, (_, heading) in APPS.items():
        w(f"### {heading}\n")
        for stage in STAGES:
            w(f"**{STAGE_NAMES[stage]}**\n")
            for line in data["apps"][key][stage]:
                w(doc_item(line))
            w("")
    w("## App blocker: general lines, by tries today\n")
    for tier in data["general"]:
        w(f"### {tier_label(tier['tries'], 'open')}\n")
        for line in tier["lines"]:
            w(doc_item(line))
        w("")
    w("## Adult-site block page (1.1, not built)\n")
    w("Never name the site. Between midnight and 5am, the late-night lines show for the first 10 tries. From 11 tries on, the count tiers win.\n")
    for tier in data["adultPage"]:
        w(f"### {tier_label(tier['tries'], 'attempt')}\n")
        for line in tier["lines"]:
            w(doc_item(line))
        w("")
    return "\n".join(o).rstrip() + "\n"


# MARK: - Signed file for the app

def payload_bytes(data):
    """What the app decodes. Sorted and compact, so the same lines give the same bytes."""
    payload = {
        "schema": SCHEMA,
        "revision": data["revision"],
        "general": [tier["lines"] for tier in data["general"]],
        "apps": data["apps"],
    }
    return json.dumps(payload, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode("utf-8")


def public_key_pem(raw_b64):
    raw = base64.b64decode(raw_b64)
    if len(raw) != 32:
        raise SystemExit("The public key must be 32 bytes.")
    der = bytes.fromhex("302a300506032b6570032100") + raw
    body = base64.b64encode(der).decode()
    return f"-----BEGIN PUBLIC KEY-----\n{body}\n-----END PUBLIC KEY-----\n"


def openssl(*args):
    result = subprocess.run(["openssl", *args], capture_output=True, text=True)
    if result.returncode != 0:
        raise SystemExit(f"openssl {args[0]} failed: {result.stderr.strip()[:300]}")
    return result.stdout


def compare_with_live(payload, url):
    """Fails if the lines changed but the revision didn't go up (phones would ignore them)."""
    try:
        with urllib.request.urlopen(url, timeout=15) as response:
            live = json.loads(response.read())
        live_payload = json.loads(base64.b64decode(live["payload"]))
    except Exception as error:  # first deploy, or the site is down: nothing to compare
        print(f"No live lines to compare with ({type(error).__name__}).")
        return
    new = json.loads(payload)
    if new["revision"] < live_payload.get("revision", 0):
        raise SystemExit(f"Revision {new['revision']} is lower than the live {live_payload['revision']}. Raise it.")
    same = {k: v for k, v in new.items() if k != "revision"} == {k: v for k, v in live_payload.items() if k != "revision"}
    if not same and new["revision"] == live_payload.get("revision"):
        raise SystemExit(f"The lines changed but revision is still {new['revision']}. Raise it in content/block_lines.json.")
    print(f"Live revision {live_payload.get('revision')}, new revision {new['revision']}, lines {'unchanged' if same else 'changed'}.")


def cmd_ota(args):
    data = load()
    errors = validate(data)
    if errors:
        raise SystemExit("Lines don't pass the check:\n" + "\n".join(errors[:30]))
    payload = payload_bytes(data)
    if args.compare_url:
        compare_with_live(payload, args.compare_url)
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        (tmp / "payload").write_bytes(payload)
        (tmp / "public.pem").write_text(public_key_pem(PUBLIC_KEY_FILE.read_text().strip()))
        openssl("pkeyutl", "-sign", "-inkey", args.key, "-rawin", "-in", str(tmp / "payload"), "-out", str(tmp / "sig"))
        # Signed with the key the app trusts? A wrong secret would ship lines every phone rejects.
        openssl("pkeyutl", "-verify", "-pubin", "-inkey", str(tmp / "public.pem"), "-rawin",
                "-in", str(tmp / "payload"), "-sigfile", str(tmp / "sig"))
        signature = (tmp / "sig").read_bytes()
    envelope = {"payload": base64.b64encode(payload).decode(), "signature": base64.b64encode(signature).decode()}
    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(envelope) + "\n")
    print(f"Wrote {out} (revision {data['revision']}, {len(payload)} bytes of lines, signature checked).")


def cmd_keygen(args):
    private = Path(args.private_out)
    if private.exists():
        raise SystemExit(f"{private} already exists.")
    private.parent.mkdir(parents=True, exist_ok=True)
    private.touch(mode=0o600)
    openssl("genpkey", "-algorithm", "ed25519", "-out", str(private))
    der = subprocess.run(["openssl", "pkey", "-in", str(private), "-pubout", "-outform", "DER"],
                         capture_output=True, check=True).stdout
    PUBLIC_KEY_FILE.write_text(base64.b64encode(der[-32:]).decode() + "\n")
    print(f"Private key: {private} (never commit it or print it). Public key written to {PUBLIC_KEY_FILE.relative_to(ROOT)}.")
    print("Next: put the private key in the LINES_SIGNING_KEY repository secret, run `build`, and ship an app update.")


def cmd_check(_args):
    data = load()
    errors = validate(data)
    stale = []
    if SWIFT_OUT.read_text(encoding="utf-8") != render_swift(data):
        stale.append(str(SWIFT_OUT.relative_to(ROOT)))
    if DOC_OUT.read_text(encoding="utf-8") != render_doc(data):
        stale.append(str(DOC_OUT.relative_to(ROOT)))
    if stale:
        errors.append(f"Out of date: {', '.join(stale)}. Run `python3 tools/lines/lines.py build`.")
    if errors:
        print(f"{len(errors)} problem(s):")
        for error in errors[:60]:
            print(" -", error)
        sys.exit(1)
    pools = sum(len(t["lines"]) for t in data["general"]) + sum(len(p) for s in data["apps"].values() for p in s.values())
    print(f"OK: revision {data['revision']}, {pools} app blocker lines, "
          f"{sum(len(t['lines']) for t in data['adultPage'])} adult page lines.")


def cmd_build(_args):
    data = load()
    errors = validate(data)
    if errors:
        print("Not built. Fix these first:")
        for error in errors[:60]:
            print(" -", error)
        sys.exit(1)
    SWIFT_OUT.write_text(render_swift(data), encoding="utf-8")
    DOC_OUT.write_text(render_doc(data), encoding="utf-8")
    print(f"Wrote {SWIFT_OUT.relative_to(ROOT)} and {DOC_OUT.relative_to(ROOT)} (revision {data['revision']}).")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("check").set_defaults(func=cmd_check)
    sub.add_parser("build").set_defaults(func=cmd_build)
    ota = sub.add_parser("ota")
    ota.add_argument("--key", required=True, help="private key PEM file")
    ota.add_argument("--out", default=str(ROOT / "website/lines/v1.json"))
    ota.add_argument("--compare-url", default=None, help=f"live file to compare revisions with, e.g. {LIVE_URL}")
    ota.set_defaults(func=cmd_ota)
    keygen = sub.add_parser("keygen")
    keygen.add_argument("--private-out", required=True)
    keygen.set_defaults(func=cmd_keygen)
    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
