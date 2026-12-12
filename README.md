# ScreenShame

ScreenShame is a brutalist screen-time accountability app for iOS 17+. It roasts you about your phone use, puts the roast on your Lock Screen, and blocks your doomscroll apps once you pass a daily limit. Everything runs on the device. There is no backend.

- **Design:** pure black `#000000`, off-white `#F5F5F5`, alarm red `#FF2A2A`, 1px `#222222` borders, monospaced and heavy rounded type, and a haptic on every button press.
- **Shared state:** `UserDefaults(suiteName: "group.com.samsec.screenshame")`, wrapped by `SharedStore`.
- **Monetization:** one non-consumable StoreKit 2 product, `com.screenshame.lifetime` ($2.99).

## Targets

| Target | Type | What it does |
|---|---|---|
| `ScreenShame` | App | Onboarding, paywall, dashboard, `StoreManager`, `ScreenTimeManager`, Shame Card generator |
| `ScreenShameWidgets` | WidgetKit | `accessoryRectangular`, `accessoryInline`, `systemSmall`, `systemMedium` |
| `ScreenShameMonitor` | DeviceActivityMonitor | Records usage milestones and raises shields when you hit your limit |
| `ScreenShameShield` | ShieldConfiguration | Black shield screen with a red warning icon, the persona's roast and a **Close App & Touch Grass** button |
| `ScreenShameShieldAction` | ShieldAction | Makes **Close App & Touch Grass** close the app, and counts each tap |
| `ScreenShameReport` | DeviceActivityReport | Draws the real Screen Time numbers inside the dashboard. Apple requires this extension for `DeviceActivityReport` |

### Shared source folders

| Folder | Compiled into |
|---|---|
| `Shared/Core` (AppGroup, SharedStore, Persona, RoastEngine with 64 roasts, ShameTime, Theme) | every target |
| `Shared/ScreenTime` (store name, schedule/event names, selection persistence, shields) | App, Monitor |
| `Shared/Report` (`DeviceActivityReport.Context.totalActivity`) | App, Report |

### Where the widget gets its numbers

Apple keeps real Screen Time data inside the Report extension, and that data can't be read back out. So the widgets and the Shame Card use an estimate:

1. The Monitor extension registers events every 15 minutes (up to 12h) for the apps you pick. Each time one fires, it writes the minutes reached to the App Group and reloads the widgets.
2. **Confess total** lets you type in today's real total from the report.

The widgets show whichever of these two numbers is higher.

## Xcode setup checklist

1. **Generate the project.** Run `brew install xcodegen && xcodegen generate`, then open `ScreenShame.xcodeproj`. To set it up by hand instead, create the six targets above and give each one the sources listed in `project.yml`.
2. **Signing.** Set your Team for all 6 targets. Bundle IDs: `com.samsec.screenshame`, plus `.widgets`, `.monitor`, `.shield`, `.shieldaction` and `.report`.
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
   - Report: `com.apple.deviceactivityui.report-extension`. It needs no principal class because it uses `@main`.
   - No usage-description string is needed. Apple shows its own Screen Time permission prompt.
6. **StoreKit.**
   - Local testing: the scheme points at `ScreenShame/Resources/ScreenShame.storekit`.
   - Production: create the non-consumable `com.screenshame.lifetime` in App Store Connect at Tier $2.99.
7. **Simulator.** The Screen Time APIs don't run in the Simulator, so the app switches to **Preview Mode** with mock data there. Test real blocking on a device.
8. Add a 1024×1024 app icon to `Assets.xcassets/AppIcon`.

## GitHub Actions CI

Both workflows generate the project from `project.yml` with XcodeGen and run on `macos-15`.

### `Build check` (`.github/workflows/build.yml`)
Runs on every push and pull request. It builds all 6 targets for the Simulator without signing, so it needs no secrets. The full log is kept as the `build-log` artifact.

### `iOS release (TestFlight)` (`.github/workflows/ios-release.yml`)
Start it from **Actions → iOS release (TestFlight) → Run workflow**. Xcode handles signing automatically through the App Store Connect API key, with no certificates or profiles to manage:
1. `xcodebuild archive -allowProvisioningUpdates -authenticationKeyPath …` signs all 6 targets.
2. `xcodebuild -exportArchive` (method `app-store-connect`) produces the `.ipa`, signed with Apple's cloud-managed distribution certificate.
3. `xcrun altool --upload-app` uploads it to TestFlight.

Each run's build number is `100 + run number`.

**Repository secrets** (Settings → Secrets and variables → Actions):

| Secret | Value |
|---|---|
| `ASC_KEY_ID` | Key ID of an App Store Connect API key with the **Admin** role. Admin is required to use cloud-managed distribution certificates |
| `ASC_ISSUER_ID` | Issuer ID shown on the same page |
| `ASC_PRIVATE_KEY` | Contents of the `.p8` file, either plain text including the BEGIN/END lines or base64-encoded |

**Apple Developer portal** (Team `6Y78R457S4`):
- App Group: `group.com.samsec.screenshame`.
- App IDs, all with App Groups turned on:
  - `com.samsec.screenshame`
  - `com.samsec.screenshame.widgets`
  - `com.samsec.screenshame.monitor`
  - `com.samsec.screenshame.shield`
  - `com.samsec.screenshame.shieldaction`
  - `com.samsec.screenshame.report`
- Turn on Family Controls (Distribution) for every App ID except `.widgets`.
- Register at least **one iPhone** under Devices. The archive step signs for development first, and Apple won't create a development profile for a team with no devices.

**App Store Connect:**
- Create the app record for `com.samsec.screenshame`.
- Create the non-consumable in-app purchase `com.screenshame.lifetime` at $2.99.
