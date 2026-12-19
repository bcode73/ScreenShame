# Roadmap

Ideas and planned work after 1.0. Nothing here is built yet unless it says so.

## Next build: resubmit 1.0 with these changes

Decided 2026-12-19: pull build 113 from review and submit a new 1.0 build (114 or later) that has all four changes, so App Review checks everything at once. The changes are on `claude/friendly-ramanujan-7gcfi7` and not merged yet. If 113 gets approved before the new build is ready, hold its release and send these as 1.0.1 instead.

- **Keep Lifetime when StoreKit stops answering (bug fix, commit b4c30b0).**
  - The bug: when StoreKit's service on the phone stopped responding, the entitlement check at launch came back empty. 1.0 then treated a paying user as free: it showed the paywall and took the blocker and adult filter down with no cooldown. A TestFlight tester hit this on 2026-12-15, together with a "Couldn't communicate with a helper application" purchase error.
  - The fix: the app now downgrades only on a refund or revocation, or when StoreKit answers and has no purchase.
- **Adult filter wording in the app (commit 95a2388).** The filter card and the locked dashboard row say "Safari and other browsers" instead of "Safari". The App Store description already says this.
- **Block screen lines per app.** The app blocker's block screen now talks about the app that's blocked. TikTok, Instagram, YouTube, Snapchat, X, Reddit and Facebook have lines of their own. So do four groups: streaming apps, games, dating apps and shopping apps. Each has 15 lines over three stages: the first block, coming back 2 to 10 times, and 11 tries or more. Every other app gets 45 general lines that escalate with each try that day, up to 50+. The copy is in [BLOCK_SCREEN_COPY.md](BLOCK_SCREEN_COPY.md) and the code in `Shared/Core/ShieldLines.swift`. Adult sites keep their own lines.
- **Block screen lines over the air.** The app downloads newer block screen lines from `https://doomroast.samsec-studio.com/lines/v1.json`, at most every 6 hours when it's opened, so wording can change without an app update.
  - Text only. The file is signed with Ed25519 (the `LINES_SIGNING_KEY` secret, used by the website workflow), and the app checks the signature against the public key it was built with and re-checks every line. If anything fails, the built-in lines stay.
  - All lines live in `content/block_lines.json`. `tools/lines/lines.py` checks them and generates the built-in Swift, the copy doc and the signed file. The build check runs `lines.py check`.
  - The request sends no IDs, cookies or user data, so the App Privacy answer stays "Data Not Collected".

**Order of steps.** Don't pull 113 until the new build is uploaded and tested, or it loses its place in the queue for nothing.
1. GitHub billing unlocked, so Actions can run.
2. Merge the branch to main. The build check passes, and the TestFlight workflow uploads the new build.
3. The website workflow publishes the new privacy policy and `/lines/v1.json`. This also confirms the `LINES_SIGNING_KEY` secret matches the app's public key.
4. Test the build on a real iPhone: Lifetime survives closing and reopening the app, the block screen shows TikTok's own lines, and lines arrive over the air (publish a test revision, see it, then publish the real lines again before review).
5. Refresh the block screen screenshot (screenshot 2). It still shows the old line ("YOU AGAIN? GET OUT." / "Brooo, you were literally just here. TikTok is closed for today..." / "Fine. Close It.").
   - In `Screenshots/ShotStages.swift`, switch `ShieldShot` from `RoastEngine` to `ShieldLines`. Use a line that names no app, for example "ONE MORE VIDEO, HUH?" / "It's always one more video. It's never one more video." / "Fine, no more".
   - Run the "App Store screenshots" workflow, frame the result with `Screenshots/frame.py`, and upload it in step 6.
   - Our copy rule keeps other apps' names out of screenshots ([BLOCK_SCREEN_COPY.md](BLOCK_SCREEN_COPY.md)). The current set breaks it in three places: the block screen ("TikTok is closed for today"), the roast style screen ("...on TikTok? Classic.") and the dashboard's Top Offenders (TikTok, Instagram, YouTube, X, Reddit, from the Preview Mode data in `DemoData`). Many screen time apps show app names, so the risk is low, but decide whether to change the other two at the same time. Change them through screenshot-only data, not `DemoData`, so the app build doesn't change.
6. In App Store Connect: Remove from Review on 1.0, choose the new build, check Lifetime Shame is still attached under In-App Purchases, upload the new block screen screenshot, paste the new review notes ([APP_REVIEW_NOTES.md](APP_REVIEW_NOTES.md), 3,977 characters) and the new description line from [APP_STORE_LISTING.md](APP_STORE_LISTING.md) ("no accounts, no ads and no analytics, and your data never leaves your phone"), then submit.

## Update right after approval: a free taste of the shield, and a "tries today" card

**Status:** planned 2026-12-19, not built. The "tries today" card is next. The trial is on hold: on 2026-12-19 the user decided against a trial for now. If it comes back, launch without it first and get 1 to 2 weeks of Lifetime sales per download from App Store Connect, so there's something to compare against.

### 1. Three free days of the shield (on hold)

**Why.** The block screen is the best thing in the app, and today only Lifetime users ever see it. A free user who sees "YOU AGAIN? GET OUT." on their own phone is far easier to sell to than one looking at screenshots.

**Apple's rule (Guideline 3.1.1).** A paid-once app may offer a free time-based trial only as a **non-consumable in-app purchase at price Free**, named like "3-day Trial". Before the trial starts, the app must say clearly how long it lasts, what stops working when it ends, and what the user pays to keep it. A plus: the trial's start date comes from Apple, so deleting and reinstalling the app doesn't restart it.

**How it would work**
- **App Store Connect:** a new non-consumable `com.screenshame.trial3day`, price Free, display name "3-day Trial". It goes in for review with the update.
- **StoreManager:** loads both products. The trial ends 3 days after the trial transaction's purchase date. `hasShieldAccess = isPremium || now < trialEndsAt`. The end date is saved in the App Group (`SharedKeys.shieldTrialEndsAt`) so the monitor extension can read it.
- **Blocker setup, for a free user who hasn't tried it:** a short screen. "Try the shield free for 3 days. One app. After 3 days the shield switches off. Keep it for $3.99, once." The button starts the trial (the $0 purchase). The adult filter stays Lifetime-only.
- **One app during the trial:** after the picker closes, a selection with more than one app or any category gets a friendly message and a Lifetime button. Apple's picker can't be limited to one app, so the app checks afterwards.
- **Arming:** `ScreenTimeManager.enableBlocker` and the monitor's `raiseShieldsIfArmed` check `hasShieldAccess` instead of `isPremium`.
- **When the trial ends:**
  - The shield switches off with no 12-hour wait. The trial ending isn't a weak moment, and blocking a free user's app after the trial would feel like a trap.
  - The monitor checks at the start of each day and whenever the limit is hit, then sends one notification: "Your 3 free days are up. The shield is off. Keep it for $3.99, once." Tapping it opens the paywall.
  - The next time the app opens, the paywall leads with "Your shield is off."
  - Apple's block screen can't open the app, so the paywall can't appear on the block screen itself.
- **During the trial:** everything works as for Lifetime, including the 12-hour disarm wait if the user disarms the shield.
- **Review notes:** add how to start and test the trial.
- **Measuring:** App Store Connect shows trial starts and Lifetime sales side by side, which gives the trial-to-paid rate with no analytics in the app.

### 2. "Tries today" card

**Why.** The block screen already counts every try, but the number only shows in blocker setup ("TOUCHED GRASS TODAY"). "I tried to open my blocked apps 23 times today" is a post people make on their own.

**How it would work**
- **The number:** the same count the block screen uses, `max(grassTouches, shieldViews)` for today. It's already in the App Group, so nothing new has to be tracked. The shield extension also keeps today's record (`SharedKeys.bestTries`), so the card can say "NEW RECORD".
- **Dashboard:** while the shield is armed (Lifetime or trial), a "TRIES TODAY 23" row under Protection. Tapping it opens the share sheet with the card.
- **The card:** a new `ShareCardView` style. A big number, a title from the general lines for that count (for example "I'M BEGGING YOU."), "tries to open my blocked apps today", and the usual Doomroast badge and App Store link. Free and trial users get the watermark, which is free marketing. The card never names apps: the main app only gets anonymous tokens from Screen Time.
- **Prompt:** from 10 tries in a day, opening the app shows a banner once that day: "23 tries today. Post it?"

## UI polish: ship with the "tries today" card

**Status:** planned 2026-12-19 from a review of the App Store screenshots, not built. Ship in the same update as the "tries today" card. Every change keeps to the design rules: a short dashboard, sentences in the normal iPhone font, monospace only for numbers and labels, and red only for today's number, primary buttons and armed or alarm states.

### Paywall (`PaywallView.swift`)

- **Shorter preview.** The preview box is 340 points tall, and its bottom half is empty. Make it shorter so the "LIFETIME GETS YOU" list starts above the buy button. Today the button covers everything after the first item.
- **Lead with the block screen.** Open the preview on the APP BLOCKER tab instead of LOCK SCREEN. `ShieldPreview` still shows the older style lines. Show a line from the new block screen pool there.
- **Center "Restore Purchases".** It shares a row with "Continue with Limited Free Version", which only shows during onboarding. In the sheet and comeback paywalls, Restore sits alone at the right edge. Center it when it's alone.

### Block screen icon

- Replace the warning triangle (`exclamationmark.triangle.fill`) with the Doomroast skull from the app icon, in red, as an image in the shield extension. People screenshot and post the block screen, and the skull tells viewers which app it is. Apple lets us change the icon, not the layout.
- Change the same icon in `ShieldShot` (screenshots) and in the paywall's `ShieldPreview`.

### Share card footer (`ShareCardView.swift`, `ShameRevealContent.swift`)

- "HOW BAD IS YOURS?" is the line that pulls viewers in, but it's 9-point text in `Theme.faint`. Make it bigger and use `Theme.dim` or `Theme.bone`.
- Add "ON THE APP STORE" next to "DOOMROAST", so someone who sees the card in a story knows where to find it. The share text has the website link, but a story only shows the image.

### Dashboard: "vs yesterday"

- Under today's big number in the report (`TotalActivityView`), one mono line: "+1H 12M VS YESTERDAY" or "-40M VS YESTERDAY". Use bone or dim, not red. It gives people a reason to open the app every day.
- How: widen the report's filter in `UsageCardView` to cover yesterday and today, and split the totals per day in `TotalActivityReport`. To verify: that `.daily(during:)` over two days gives one segment per day. Also check the line fits: the app gives the report a fixed height, and content that runs too long is cut off at the bottom.
- Real phones already show app icons in Top Offenders (`Label(token)`). Preview Mode and the screenshots can't, because sample data has no app tokens.

### Roast style screen

- The bottom 40% of the screen is empty. Under the selected style's card, show one more example from that style: its full block screen line, title and text.

### Readability

- `Theme.faint` (30% white) is about 2.4:1 contrast on black. Readable text needs 4.5:1. It's used in 18 places, including the share card footer and the rank numbers in Top Offenders. Keep `faint` for decoration such as dividers and the watermark, and move text to `Theme.dim` (about 5.8:1).
- `Theme.body` uses fixed sizes, so sentences don't grow with the phone's text size setting. Let body text scale, and check the dashboard and paywall at larger sizes.

## 1.1: our own block page for adult sites

**Status:** planned for 1.1. The full plan is in [ADULT_FILTER_PLAN.md](ADULT_FILTER_PLAN.md), and the blocklist (29,315 domains) is in `data/blocklist/`. The notes below are the original idea.

### Why

Today the adult filter is Apple's built-in filter (`ManagedSettings` `webContent.blockedByFilter`). When it blocks a site, the browser shows Apple's own "Restricted" page, and apps can't restyle it. A Doomroast block page (black and red, a roast, the 12-hour message) would make a much better TikTok moment: "I tried a site and my own app hit me with this."

### How it could work (Option 1, recommended)

- Add a **Network Extension content filter** to the app:
  - `NEFilterDataProvider` checks each new web flow's hostname against a list.
  - `NEFilterControlProvider` supplies a custom block page (a "remediation" page, styled like the app).
  - Our blocking would return a remediation verdict for listed hosts.
- Bundle a large list of known adult domains in the app. Match on the domain and its subdomains.
- The list must **never** appear anywhere in the UI, and the block page must never name the site. Same rule as the rest of the app.
- Keep Apple's filter on as well. It catches sites our list misses.

### To verify before building

- That a content filter can run on a personal, unsupervised iPhone with our Family Controls (individual) authorization, and which Network Extension entitlement it needs.
- That the custom block page shows in Safari, Chrome, Edge and other browsers, and in apps' in-app browsers.
- Which page wins when Apple's filter and ours both block the same site. Apple's check may run first and show its own page.
- Battery and speed impact of checking every flow against a large list.

### Catches

- **Privacy:** the filter sees every hostname the phone opens. It all stays on the phone, but these all need updating:
  - the review notes (`docs/APP_REVIEW_NOTES.md` says the app "never sees browsing");
  - the listing's privacy section;
  - the website privacy policy;
  - possibly the App Privacy answers in App Store Connect.
- **App Review** may ask questions about a content filter. Add a clear section to the review notes.
- **Size:** about a week of work plus testing on a real phone.

### Option 2 (smaller, limited)

Reuse the app blocker's shield, which already has our design, for websites through `shield.webDomains`. The catch is that Apple only gives opaque tokens for sites the user picks in `FamilyActivityPicker`. We can't load a ready-made domain list into it. That makes it fine for a user's own few sites, not for "all adult sites".
