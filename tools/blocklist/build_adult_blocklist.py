#!/usr/bin/env python3
"""Build Doomroast's adult-site blocklist for the 1.1 content filter.

The list comes from two open-source blocklists:
  - The Block List Project "porn" list (Unlicense), about 950k domains, broad.
  - Sinfonietta's pornography hosts (MIT), about 54k domains, curated.

The core list keeps the domains that both sources list, which are high confidence,
plus the well-known sites in must_block.txt. That comes to about 29k domains, small
enough for the filter extension to hold in memory. Apple's own adult filter stays on
as a backup for anything the core list misses.

Checks that make the build fail:
  - a must_block.txt site is missing from both sources, or from the output;
  - a never_block.txt site ends up in the output.

Usage (sources can be URLs or local files):
  python3 tools/blocklist/build_adult_blocklist.py
  python3 tools/blocklist/build_adult_blocklist.py --blocklistproject porn-nl.txt --sinfonietta hosts
  python3 tools/blocklist/build_adult_blocklist.py --full build/adult-domains-full.txt

The domains are data for the filter only. Never show them in the app.
"""

import argparse
import datetime
import hashlib
import pathlib
import re
import sys
import urllib.request

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent.parent

BLOCKLISTPROJECT_URL = "https://blocklistproject.github.io/Lists/alt-version/porn-nl.txt"
SINFONIETTA_URL = "https://raw.githubusercontent.com/Sinfonietta/hostfiles/master/pornography-hosts"
DEFAULT_OUTPUT = ROOT / "data" / "blocklist" / "adult-domains-core.txt"

DOMAIN = re.compile(r"^(?=.{4,253}$)([a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$")


def read_source(location: str) -> bytes:
    if location.startswith(("http://", "https://")):
        request = urllib.request.Request(location, headers={"User-Agent": "blocklist-builder"})
        with urllib.request.urlopen(request, timeout=120) as response:
            return response.read()
    return pathlib.Path(location).read_bytes()


def normalize(name: str):
    name = name.strip().lower().rstrip(".")
    if name.startswith("www."):
        name = name[4:]
    return name if DOMAIN.match(name) else None


def parse(data: bytes) -> set:
    """Reads a plain domain list or a hosts file ("0.0.0.0 example.com")."""
    domains = set()
    for raw in data.decode("utf-8", errors="ignore").splitlines():
        line = raw.split("#", 1)[0].strip()
        if not line:
            continue
        parts = line.split()
        name = parts[1] if len(parts) >= 2 and parts[0] in ("0.0.0.0", "127.0.0.1") else parts[0]
        domain = normalize(name)
        if domain:
            domains.add(domain)
    return domains


def read_names(path: pathlib.Path) -> list:
    names = []
    for raw in path.read_text().splitlines():
        line = raw.split("#", 1)[0].strip()
        if line:
            names.append(normalize(line) or sys.exit(f"Not a domain in {path.name}: {line}"))
    return names


def write_list(path: pathlib.Path, domains: set, header: list) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    body = "\n".join(sorted(domains))
    path.write_text("\n".join(f"# {line}" if line else "#" for line in header) + "\n" + body + "\n")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--blocklistproject", default=BLOCKLISTPROJECT_URL, help="URL or file")
    parser.add_argument("--sinfonietta", default=SINFONIETTA_URL, help="URL or file")
    parser.add_argument("--output", default=str(DEFAULT_OUTPUT), help="core list to write")
    parser.add_argument("--full", help="also write every domain from either source here (not committed)")
    args = parser.parse_args()

    raw_bp = read_source(args.blocklistproject)
    raw_sf = read_source(args.sinfonietta)
    bp, sf = parse(raw_bp), parse(raw_sf)
    must_block = read_names(HERE / "must_block.txt")
    never_block = set(read_names(HERE / "never_block.txt"))

    missing = [d for d in must_block if d not in bp and d not in sf]
    if missing:
        sys.exit(f"must_block.txt sites missing from both sources: {missing}")

    core = ((bp & sf) | set(must_block)) - never_block
    leaked = sorted(core & never_block)
    if leaked:
        sys.exit(f"never_block.txt sites in the output: {leaked}")
    absent = [d for d in must_block if d not in core]
    if absent:
        sys.exit(f"must_block.txt sites not in the output: {absent}")

    today = datetime.date.today().isoformat()
    sources = [
        f"Block List Project porn list (Unlicense): {BLOCKLISTPROJECT_URL}",
        f"  {len(bp):,} domains, sha256 {hashlib.sha256(raw_bp).hexdigest()}",
        f"Sinfonietta pornography hosts (MIT, see NOTICE.md): {SINFONIETTA_URL}",
        f"  {len(sf):,} domains, sha256 {hashlib.sha256(raw_sf).hexdigest()}",
    ]
    header = [
        "Doomroast adult-site blocklist, core: domains in both sources plus must_block.txt.",
        "Data for the 1.1 content filter only. Never show these in the app.",
        f"Built {today} by tools/blocklist/build_adult_blocklist.py",
        "",
        *sources,
        "",
        f"{len(core):,} domains. A host is blocked if it or a parent domain is listed.",
    ]
    write_list(pathlib.Path(args.output), core, header)
    print(f"Core list: {len(core):,} domains -> {args.output}")

    if args.full:
        full = (bp | sf | set(must_block)) - never_block
        write_list(pathlib.Path(args.full), full, [
            "Doomroast adult-site blocklist, full: every domain from either source.",
            f"Built {today}. For evaluation only; not committed.",
            "",
            *sources,
        ])
        print(f"Full list: {len(full):,} domains -> {args.full}")


if __name__ == "__main__":
    main()
