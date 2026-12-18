Doomroast shows the user their own Screen Time and roasts them about it. There is no account, no login and no backend. User data stays on the device.

PLEASE TEST ON A REAL iPHONE
Screen Time (Family Controls, individual authorization) does not run in the Simulator.
1. Onboarding: pick a roast style, make a guess, tap "Check my real number". iOS asks for Face ID or the passcode. This is Apple's Screen Time permission for the device owner. It is not parental control.
2. The reveal shows the user's Screen Time through Apple's DeviceActivityReport extension. Its roast can name the user's own most-used app or a common website ("2h 28m on TikTok..."). That happens inside Apple's report extension: the app never receives app names, usage numbers or browsing data.
If access is denied, tap "Continue in Preview Mode" to see the app with sample data.

IN-APP PURCHASE
One non-consumable: com.screenshame.lifetime. It unlocks all 9 roast styles, live widgets, the app blocker and the adult-site filter. Restore Purchases is on the paywall and in Settings. Free users keep the Realist roast style, the Screen Time reveal, share cards and one basic widget.

APP BLOCKER (Lifetime)
Dashboard > Protection > App blocker: tap "01 · TARGETS", pick an app or a category, choose 15m, tap "Arm the shield". After 15 minutes of use that day the app shows a custom shield with a roast. Coming back the same day makes the message firmer ("YOU AGAIN? GET OUT."), and popular apps get lines of their own. Picking a category also blocks matching websites in Safari (Apple's ManagedSettings web domain shield). "Disarm (takes 12 hours)" starts a 12-hour countdown on purpose, so the blocker can't be switched off in a weak moment, and "Keep it armed" cancels it. While armed, the user can only make the blocker stricter. To remove all shields at once, turn off Doomroast in Settings > Screen Time or delete the app. In Preview Mode (no Screen Time access) disarming is instant.

ADULT-SITE FILTER (Lifetime)
Dashboard > Protection > Adult-site filter > "Block adult sites" turns on Apple's built-in web content filter (ManagedSettings webContent.blockedByFilter), which applies in Safari and in other browsers such as Edge. The app keeps no list of sites and never sees browsing. Turning it off takes a 12-hour countdown on purpose, and "Keep it on" cancels it. The user can still remove it at any time by turning off Doomroast in Settings > Screen Time, or by deleting the app.

WIDGETS
The "Auto-track for widgets" button in the Today card asks the user to pick "All Apps & Categories". A DeviceActivity schedule then records usage in 15-minute steps for the widgets. Auto-tracking never blocks anything. Widgets: Lock Screen and Home Screen, all sizes. Live numbers need Lifetime.

BLOCK SCREEN LINES
The block screen's jokes are built in. To refresh wording without an update, the app also downloads a signed text file of lines from https://doomroast.samsec-studio.com/lines/v1.json, at most every 6 hours. Text only: no code, features or settings. The request sends nothing about the user. If the file fails a check, the built-in lines are used.

NOTIFICATIONS
Optional and off by default. The user can turn on one local roast notification at 9pm. No push server.

PRIVACY
No data collection, no analytics, no ads, no third-party SDKs. Data is stored in the app's App Group only. The app's only network request is that lines file.
Privacy policy: https://doomroast.samsec-studio.com/privacy
Support: https://doomroast.samsec-studio.com/support

CONTENT
The roasts are light comedy about the user's own phone use, written for adults. No profanity, no slurs, and nothing about anyone other than the user. Popular apps and sites are named only when they're in the user's own Screen Time or the user blocked them. Adult sites are never named anywhere in the app. If Screen Time shows time on one, the dashboard may say something like "Bro. 47m on that site. Close the tab." without naming it.
