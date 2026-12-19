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
5. In App Store Connect: Remove from Review on 1.0, choose the new build, check Lifetime Shame is still attached under In-App Purchases, paste the new review notes ([APP_REVIEW_NOTES.md](APP_REVIEW_NOTES.md), 3,977 characters) and the new description line from [APP_STORE_LISTING.md](APP_STORE_LISTING.md) ("no accounts, no ads and no analytics, and your data never leaves your phone"), then submit.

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
