# Doomroast

> App Store name: **Doomroast: Screen Time Roast** · Home Screen name: **Doomroast**. The Xcode project, targets and folders keep the internal name `ScreenShame`.

Doomroast is a brutalist screen-time accountability app for iOS 17+. It roasts you about your phone use, puts the roast on your Lock Screen, and blocks your doomscroll apps once you pass a daily limit. Everything runs on the device. There is no backend.

- **Design:** pure black `#000000`, off-white `#F5F5F5`, alarm red `#FF2A2A`, 1px `#222222` borders, monospaced and heavy rounded type, and a haptic on every button press.
- **Shared state:** `UserDefaults(suiteName: "group.com.samsec.screenshame")`, wrapped by `SharedStore`.
- **Monetization:** one non-consumable StoreKit 2 product, `com.screenshame.lifetime` ($3.99 in the US, ₦1,500 in Nigeria).

## Targets

| Target | Type | What it does |
|---|---|---|
| `ScreenShame` | App | Onboarding, paywall, dashboard, `StoreManager`, `ScreenTimeManager`, Shame Card generator |
| `ScreenShameWidgets` | WidgetKit | `accessoryRectangular`, `accessoryCircular`, `accessoryInline`, `systemSmall`, `systemMedium`, `systemLarge`, plus a shuffle button (AppIntent) |
| `ScreenShameMonitor` | DeviceActivityMonitor | Records usage milestones and raises shields when you hit your limit |
| `ScreenShameShield` | ShieldConfiguration | Black shield screen with a red warning icon and a roast in the chosen style that escalates on every repeat attempt that day |
| `ScreenShameShieldAction` | ShieldAction | Makes the shield's button close the app, and counts each tap (the count drives the escalation) |
| `ScreenShameReport` | DeviceActivityReport | Draws the real Screen Time numbers inside the dashboard. Apple requires this extension for `DeviceActivityReport` |

### Shared source folders

| Folder | Compiled into |
|---|---|
| `Shared/Core` (AppGroup, SharedStore, Persona, RoastEngine with 288 roasts, ShameTime, Theme) | every target |
| `Shared/ScreenTime` (store name, schedule/event names, selection persistence, shields) | App, Monitor |
| `Shared/Report` (`DeviceActivityReport.Context.totalActivity`) | App, Report |

### Roast styles

Nine personas live in `Shared/Core/Persona.swift`, written for US/UK audiences (the $3.99 Lifetime unlock is priced as an impulse buy there). The Realist is free; the rest need Lifetime.

| Style | Voice |
|---|---|
| 🧮 The Realist (free) | Plain math: days per year, share of the waking day |
| 💔 Toxic Ex | Petty and always right |
| 🫵 Brutal Best Friend | Group-chat energy |
| 🧠 Gen-Z Brainrot | Slang, no filter |
| 🥲 Disappointed Mom | Guilt, sighs, cold dinner |
| 🧔 Unimpressed Dad | Pays the phone bill, has notes |
| 💼 Passive-Aggressive Boss | Corporate email speak |
| ⏳ Future You | Regret from ten years ahead |
| 🛋️ The Therapist | Calm questions that hurt |

`RoastEngine` gives each style 16 roasts (4 per usage tier), short Lock Screen verdicts, 5 nightly nudges, a limit-hit notice and its own block-screen copy. The block screen gets harsher each time you come back to something blocked that day, whether you tapped Close or just swiped home and reopened it: first a normal roast, then red titles that get blunter each time ("YOU AGAIN? GET OUT.", "BACK ALREADY? WE SAID NO.", then `ATTEMPT #6. GO AWAY.`) over longer lines that talk to you like a friend ("Brooo, you were literally just here. TikTok is closed for today..."). Adult sites get their own casual lines ("Brooooo. Not this site. Not tonight. Close it.") that never name the site, and the button label goes from **Close App & Touch Grass** to **Close It. I'm Weak.** The Lock Screen widget uses `RoastEngine.widgetRoast`, which picks a roast of 64 characters or fewer so the line isn't cut off.

`AppRoast` writes the headline roast in the dashboard report and the onboarding reveal. Only the report extension can see app names, so it names your top app and its time ("3h 12m on TikTok and you still can't dance..."), with lines for about 20 common apps and app types and a fallback for any other app. When the top app is a browser, it roasts the busiest website instead (Safari reports sites to Screen Time), but only sites on a fixed safe list (YouTube, Reddit, X, Wikipedia, news sites, ChatGPT and so on), so it can never name an adult, medical or gambling site. Time on adult sites is detected but never named: while the adult filter is off, the dashboard roast sometimes says "Brooooo, it's already 47m on that site. You should leave now. Nobody wants you there." Only one line mentions the filter, lightly. The onboarding reveal never mentions it. A busy site also gets the odd roast when the top app is something else. It also has a few lines built on pickups, first pickup and longest session. With no clear top app it falls back to the style's roast. Widgets, the block screen, notifications and Shame Cards only know the total, so they keep using `RoastEngine`.

### Adult-site filter

`AdultFilterCard` (Lifetime) turns on Apple's built-in adult content filter (`webContent.blockedByFilter = .auto()`) in its own named store, `com.screenshame.adultfilter`, so disarming the blocker leaves it alone. Switching it on is instant. Switching it off starts a 12-hour countdown (`SharedStore.adultFilterOffAt`) that can be cancelled. When it ends, a one-shot DeviceActivity schedule (`CooldownWake`, `.adultFilterOff`) wakes the monitor to remove the filter, even with the app closed; the app and the midnight interval also finish it if that wake is missed. A local notification says when the 12 hours are up. A refund removes the filter along with the blocker. It's a speed bump, not a lock: revoking Doomroast's Screen Time access in iOS Settings, or deleting the app, removes it at once.

Blocked sites show Apple's own "Restricted" page, which apps can't restyle. A Doomroast-styled block page is planned for 1.1: see [docs/ADULT_FILTER_PLAN.md](docs/ADULT_FILTER_PLAN.md). Its blocklist is built by `tools/blocklist/build_adult_blocklist.py` into `data/blocklist/`.

### Blocker disarm cooldown

"Disarm" starts the same 12-hour countdown (`SharedStore.blockerOffAt`, `BlockerDisarm`, `.blockerDisarm` wake) and can be cancelled with "Keep it armed". While the blocker is armed with Screen Time access (`ScreenTimeManager.isEnforcing`), changes may only make it stricter: the limit can go down, not up, and the picker can add targets, not remove them (`FamilyActivitySelection.covers`). In Preview Mode nothing is really blocked, so disarming is instant. A refund disarms at once.

### Where the widget gets its numbers

Apple keeps real Screen Time data inside the Report extension, and that data can't be read back out. So the widgets and the Shame Card use an estimate:

1. **Auto-tracking** (dashboard, "Auto-track for widgets" in the Today card): the user picks "All Apps & Categories" once. A separate `com.screenshame.tracking` DeviceActivity schedule then fires an event every 15 minutes of total use (up to 12h). The Monitor writes the minutes reached to the App Group (`totalMinutes`) and reloads the widgets when the number moves (iOS limits widget refreshes, so repeats are skipped). This is kept apart from the blocker, so it never changes the blocker's limit.
2. The blocker's own events do the same for the apps it watches (`trackedMinutes`).
3. **Confess** lets you type in today's real total from the report. It stays until midnight. "Clear" next to Confess drops it.

The widgets show the highest of these three numbers. With none of them set up, they show a "No number yet" setup state that links to the app.

## Xcode setup checklist

1. **Generate the project.** Run `brew install xcodegen && xcodegen generate`, then open `ScreenShame.xcodeproj`. To set it up by hand instead, create the six targets above and give each one the sources listed in `project.yml`.
2. **Signing.** Set your Team for all 6 targets. Bundle IDs: `Com.samsec.ScreenShame`, plus `.widget`, `.activitymonitor`, `.shieldconfig`, `.shieldhandler` and `.activityreport`.
3. **Capabilities** (Signing & Capabilities tab):
   - **App Groups** → `group.com.samsec.screenshame` on **all 6 targets**.
   - **Family Controls** on App, Monitor, Shield, ShieldAction and Report.
   - **In-App Purchase** on the App.
4. **Family Controls entitlement.** Development builds work on a real device right away. Distribution (TestFlight or the App Store) needs Apple's approval: request it at developer.apple.com/contact/request/family-controls-distribution for the app **and each extension's bundle ID**.
5. **Info.plist keys** (`project.yml` already sets these):
   - App: `CFBundleURLTypes` → scheme `screenshame`, used by the widgets' deep links. Also `UIUserInterfaceStyle = Dark` and portrait-only orientation.
   - Widgets: `NSExtension.NSExtensionPointIdentifier = com.apple.widgetkit-extension`.
   - Monitor: `com.apple.deviceactivity.monitor-extension`, principal class `$(PRODUCT_MODULE_NAME).DeviceActivityMonitorExtension`.
   - Shield: `com.apple.ManagedSettingsUI.shield-configuration-service`, principal class `$(PRODUCT_MODULE_NAME).ShieldConfigurationExtension`.
   - ShieldAction: `com.apple.ManagedSettings.shield-action-service`, principal class `$(PRODUCT_MODULE_NAME).ShieldActionExtension`.
   - Report: an **ExtensionKit** extension (`type: extensionkit-extension`, embedded in `ScreenShame.app/Extensions`) with `EXAppExtensionAttributes.EXExtensionPointIdentifier = com.apple.deviceactivityui.report-extension`. It needs no principal class because it uses `@main`. Built as a classic app extension, App Store Connect rejects the upload.
   - Every target sets `CFBundleDisplayName` (App Store Connect requires it on extensions) and `TARGETED_DEVICE_FAMILY = 1`, because XcodeGen's iOS preset would otherwise make each target iPhone + iPad, and iPad builds must support every orientation.
   - App icon: one 1024×1024 PNG with no alpha channel in `Assets.xcassets/AppIcon.appiconset`. Xcode generates the other sizes and `CFBundleIconName`.
   - No usage-description string is needed. Apple shows its own Screen Time permission prompt.
6. **StoreKit.**
   - Local testing: the scheme points at `ScreenShame/Resources/ScreenShame.storekit`.
   - Production: create the non-consumable `com.screenshame.lifetime` in App Store Connect at $3.99 (Nigeria: custom price ₦1,500).
7. **Simulator.** The Screen Time APIs don't run in the Simulator, so the app switches to **Preview Mode** with mock data there. Test real blocking on a device.
8. Add a 1024×1024 app icon to `Assets.xcassets/AppIcon`.

## GitHub Actions CI

Both workflows generate the project from `project.yml` with XcodeGen and run on `macos-26` (Xcode 26). App Store Connect only accepts builds made with the iOS 26 SDK or later; the app itself still runs on iOS 17 and up, because the deployment target is 17.0.

### `Build check` (`.github/workflows/build.yml`)
Runs on every push and pull request. It builds all 6 targets for the Simulator without signing, so it needs no secrets. The full log is kept as the `build-log` artifact.

### `iOS release (TestFlight)` (`.github/workflows/ios-release.yml`)
Start it from **Actions → iOS release (TestFlight) → Run workflow**. It signs directly for App Store distribution, so **no registered devices are needed**:
1. [codemagic-cli-tools](https://github.com/codemagic-ci-cd/cli-tools), installed with `pip`, uses the App Store Connect API to:
   - create or fetch the Apple Distribution certificate that matches `CERTIFICATE_PRIVATE_KEY` (or the key inside `DIST_CERT_P12`);
   - create or fetch an App Store provisioning profile for each of the 6 bundle IDs.
2. `xcode-project use-profiles` applies a profile to every target.
3. `xcode-project build-ipa` archives and exports the app.
4. `xcrun altool --upload-app` uploads it to TestFlight.

Each run's build number is `100 + run number`.

**Repository secrets** (Settings → Secrets and variables → Actions):

| Secret | Value |
|---|---|
| `ASC_KEY_ID` | Key ID of an App Store Connect API key with the **Admin** role |
| `ASC_ISSUER_ID` | Issuer ID shown on the same page |
| `ASC_PRIVATE_KEY` | Contents of the `.p8` file, either plain text including the BEGIN/END lines or base64-encoded |
| `CERTIFICATE_PRIVATE_KEY` | RSA private key in PEM format, made once with `ssh-keygen -t rsa -b 2048 -m PEM -f screenshame_cert_key` (just press Enter at the passphrase prompts; works in Windows PowerShell). Paste the contents of `screenshame_cert_key`, not the `.pub` file. Keep the file safe, because the distribution certificate is tied to it |
| `DIST_CERT_P12` | Optional, and used instead of `CERTIFICATE_PRIVATE_KEY` when set. Base64 of an existing distribution certificate `.p12` (for example one Codemagic generated). Use it when your account is already at Apple's limit of three Distribution certificates. In PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\path\to\cert.p12")) \| Set-Clipboard` |
| `DIST_CERT_P12_PASSWORD` | The password for that `.p12` |
| `LINES_SIGNING_KEY` | Ed25519 private key (PEM) that signs the block screen lines the app downloads. Used by the website workflow. Its public half is `tools/lines/signing_public_key.txt`, built into the app, so replacing the key needs an app update (`python3 tools/lines/lines.py keygen`) |

**Apple Developer portal** (Team `6Y78R457S4`):
- App Group: `group.com.samsec.screenshame`.
- App IDs, all with App Groups turned on:
  - `Com.samsec.ScreenShame`
  - `Com.samsec.ScreenShame.widget`
  - `Com.samsec.ScreenShame.activitymonitor`
  - `Com.samsec.ScreenShame.shieldconfig`
  - `Com.samsec.ScreenShame.shieldhandler`
  - `Com.samsec.ScreenShame.activityreport`
- Turn on Family Controls (Distribution) for every App ID except `.widgets`.
- A team can have at most two or three Apple Distribution certificates. If the limit is reached, revoke an unused one under **Certificates** so the workflow can create its own.

**App Store Connect:**
- Create the app record for `Com.samsec.ScreenShame`.
- Create the non-consumable in-app purchase `com.screenshame.lifetime` at $3.99.

## Website

The site lives in `website/`: a landing page plus `privacy`, `terms`, `support` and `404`. It's hosted on the Cloudflare Pages project `doomroast` at **https://doomroast.samsec-studio.com**. The app links to it from the paywall and from Settings (`AppLinks` in `Shared/Core/AppGroup.swift`).

`.github/workflows/website.yml` deploys the site on every push that changes `website/` or the block screen lines. It needs the repository secret `CLOUDFLARE_API_TOKEN`, with the **Cloudflare Pages: Edit** permission. With `LINES_SIGNING_KEY` set, it also signs and publishes `/lines/v1.json`, the block screen lines the app downloads.

**Block screen lines.** All of them live in `content/block_lines.json`. To change one without an app update: edit the JSON, raise `revision` by 1, run `python3 tools/lines/lines.py build`, commit and push. The website workflow publishes the signed file, and phones with build 114 or later pick it up the next time Doomroast is opened (at most every 6 hours). The app checks the signature and every line, and falls back to its built-in lines. Text only: Apple doesn't allow downloading code. The full list and rules are in [docs/BLOCK_SCREEN_COPY.md](docs/BLOCK_SCREEN_COPY.md).

URLs to enter in App Store Connect:

| Field | URL |
|---|---|
| Privacy Policy URL | https://doomroast.samsec-studio.com/privacy |
| Support URL | https://doomroast.samsec-studio.com/support |
| Marketing URL | https://doomroast.samsec-studio.com |

Support email: **support@samsec-studio.com**, forwarded by Cloudflare Email Routing. The app opens it from Settings (`AppLinks.supportEmail`).

## Growth features

- **Onboarding order: Hook → Persona → Guess → Permission → Reveal → Paywall.** Picking a roaster and guessing first means the Screen Time prompt arrives when the user already wants the answer. The permission screen speaks in the persona's name ("Let your ex check your phone.") and warns that iOS will ask for Face ID.
- **Guess vs reality.** The guess is saved in the App Group (`SharedStore.guessMinutes`); the reveal, drawn by the report extension, shows "YOU GUESSED 2H · OFF BY 4H 42M" next to the real number.
- **Dare a friend.** The reveal has a share link to the App Store page with the user's guess in the message. Shame Card messages also link straight to the App Store (`AppLinks.appStore`).
- **Comeback paywall.** `PaywallPrompter` shows the paywall once more ("Still scrolling? Make it stop.") the first time a free user opens the app on a later day.
- **Reveal uses a daily average.** The onboarding reveal reads the last 7 days and averages the full ones, so someone installing at 8am is roasted for a normal day instead of 20 minutes. With no history it falls back to today, and with no data at all it says so instead of showing "0m".
- **Screenshot-ready.** The reveal carries a "ROASTED BY DOOMROAST" line, and Shame Card share text includes the website link.
- **Nightly roast (free, opt-in).** A dashboard card asks for notification permission and queues the next 7 nights at 9pm, each with a different line in the user's persona voice. The queue is topped up every time the app opens. Premium users with the blocker armed also get one notification when the shield goes up.
- **Rating prompt.** `ReviewPrompter` asks for an App Store rating right after a purchase, or on the third day someone opens the app. Apple caps the prompt at three times a year.
- **Link previews.** `website/og.png` plus Open Graph and Twitter tags give the site a proper card when shared.

## Privacy

Doomroast has no backend, analytics, ads or tracking, so in App Store Connect the **App Privacy** answer is **"No, we do not collect data from this app"** (the label shows "Data Not Collected"):

- Screen Time data never leaves the phone. Apple keeps it inside the sandboxed report extension, and picked apps arrive as anonymous tokens.
- Apple processes the in-app purchase. Apple's own purchase handling doesn't count as the developer collecting data.
- Settings live in the app group's `UserDefaults` on the device. Apple only counts data as "collected" when it's sent off the device.
- The block screen lines download (`LineUpdates`, from build 114) fetches one static file from our website with no cookies, IDs or user data. Downloading content isn't collecting data, so the answer stays the same. Never add IDs, analytics or user data to that request.

`Shared/Privacy/PrivacyInfo.xcprivacy` is the privacy manifest, bundled into all six targets. It declares no tracking, no collected data, and the `UserDefaults` required-reason codes `1C8F.1` (app group) and `CA92.1` (the `.standard` fallback). If you add an SDK or start sending data anywhere, update both the manifest and the App Privacy answers.
