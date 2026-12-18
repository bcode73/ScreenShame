# 1.1 plan: Doomroast's own adult-site block page

**Status:** planned, not built. Start after 1.0 is approved and 1.0.1 (the purchase-check fix) has shipped. GitHub Actions must be unlocked first (the account's billing issue), since every build runs there.

## Goal

One tap on **"Block adult sites"** and every adult site the phone opens, in Safari, Chrome, Edge or any other browser, shows **Doomroast's own block page** instead of Apple's plain "Restricted" page. The page roasts the user, never names the site, and switching the filter off still takes 12 hours.

**Why:** it's the strongest TikTok moment the app has ("I tried a site and my own app hit me with this"). The user's real test, where Edge was blocked too, already showed the story works.

## What the user sees

1. On the Adult-site filter card (Lifetime), they tap **Block adult sites**. This is the same button as today.
2. **The first time only**, iOS asks them to allow Doomroast to filter network content. The card explains this in one line before the prompt.
3. From then on, opening a listed site in any browser shows the Doomroast block page:
   - Black background, red accent, big type, the same look as the app blocker's shield.
   - The title and line come from the existing adult block-screen pool, which never names the site (`RoastEngine.adultShieldTitle` and `adultShieldSubtitle`, for example "BROOOOO. NO."). Repeat visits get the firmer lines, the same as the app blocker.
   - A line saying the filter is on and that switching it off takes 12 hours.
   - A button, such as "Roast me properly", that opens Doomroast. See "Open questions" for what the page can hold.
4. Switching it off works as it does today: a 12-hour countdown that can be cancelled. Deleting the app, or revoking Screen Time access, removes it at once.

## How it works

### Two new app extensions (Network Extension content filter)

| Target | Bundle ID | Job |
|---|---|---|
| Filter data provider (`NEFilterDataProvider`) | `Com.samsec.ScreenShame.filterdata` | Sees each browser page load (`NEFilterBrowserFlow`) and checks its host against the list. Blocks listed hosts and allows everything else. Keeps no record. |
| Filter control provider (`NEFilterControlProvider`) | `Com.samsec.ScreenShame.filtercontrol` | Provides the block page content ("remediation") and can refresh rules. |

- **Entitlement:** Network Extensions, content filter provider, on both extensions and the app. Each new App ID needs the right capabilities ticked in the developer portal, and possibly **Family Controls (Distribution)** too. The account approval from 12 December covers new App IDs, but it has to be ticked on each one, as we learned with build 112.
- **Turning it on:** the app configures `NEFilterManager` with `filterBrowsers = true` and `filterSockets = false`. It only looks at browser page loads, not every app's traffic, which is better for privacy and battery.
- **No supervision needed (to verify):** since iOS 16, a content filter can run on a personal iPhone when the app holds Family Controls authorization, which Doomroast already asks for at setup.
- **App Group:** the list and the on/off state are shared through `group.com.samsec.screenshame`, like everything else.
- **Matching:** lowercase the host, strip `www.`, then check the host and each parent domain against a `Set<String>` built from the list. For `a.b.example.com` that means `a.b.example.com`, then `b.example.com`, then `example.com`. A handful of lookups per page load.

### The blocklist

- File: `data/blocklist/adult-domains-core.txt`, built by `tools/blocklist/build_adult_blocklist.py`.
- **29,315 domains** as of 18 December 2026:
  - the domains listed by both open-source sources, which are high confidence;
  - plus the well-known sites in `tools/blocklist/must_block.txt`.
  - About 450 KB, small enough to keep in memory in the extension.
- Sources and licenses are in `data/blocklist/NOTICE.md`: the Block List Project (Unlicense) and Sinfonietta (MIT). Both allow use in a paid app. Add the MIT notice to the app's acknowledgements.
- Safety checks in the build:
  - all 75 `must_block.txt` sites must be in the output;
  - no `never_block.txt` site may be, such as Reddit, X, Tumblr or Discord. Only listed subdomains of those, like `nsfw.reddit.com`, get blocked.
- A **full list** (about 977k domains, `--full`) exists for evaluation. It's too big to load as a set. Only consider it later, with a compact hashed format, if the core list misses too much.
- Refresh the list before each release by re-running the script and committing the result.
- **The list never appears in the app's UI**, the same rule as everywhere else.

### Apple's filter stays as a backup

Keep `webContent.blockedByFilter` on as well, so sites missing from our list are still blocked, with Apple's page. One of the first tests decides how the two work together. If Apple's check runs first, sites on both lists will show Apple's page, and we may turn Apple's filter off while ours is on.

## Open questions (prototype first)

Answer these with a small TestFlight prototype before building the full feature:

1. **How custom can the block page be?** iOS shows a blocked page itself, using content the control provider supplies (the remediation map). It may allow a fully designed page, or only our own text and a button on a system page.
   - If only text and a button: the page carries the roast line, and the button opens Doomroast (`screenshame://` link) to a full-screen roast in our design. That still works for TikTok.
2. **Which browsers show it?** Test Safari, Chrome, Edge, Firefox, Brave, and the in-app browsers in TikTok, Instagram and X. In the EU, browsers with their own engine may not go through the filter at all.
3. **Apple's filter versus ours:** which page appears when both block the same site?
4. **The permission flow:** the exact iOS prompt, and whether it works with our individual Family Controls authorization on an unsupervised phone.
5. **Can the user remove the filter in Settings** (General, VPN & Device Management) without waiting the 12 hours? If so, say so honestly in the copy, as we do for deleting the app.
6. **Memory and speed:** the extension's memory use with 29k domains, and any delay on page loads.

## Privacy and App Review

The filter sees the address of every page a browser opens. It all happens on the phone, with nothing stored, logged or sent anywhere. Everything that currently says the app "never sees browsing" has to change, in the same release:

- `docs/APP_REVIEW_NOTES.md`: a new section explaining the content filter, the on-device check against a bundled list, and how to test it.
- The website privacy policy, and the listing's privacy section in `docs/APP_STORE_LISTING.md`.
- App Store Connect, App Privacy: probably still "Data Not Collected", since nothing leaves the device. Re-check Apple's definitions at the time.
- **A test domain for reviewers:** put a harmless page such as `blocktest.doomroast.samsec-studio.com` on our own site, and have the app always block it. Reviewers can then see the block page without visiting an adult site, and it doubles as our own smoke test.

## Milestones

| # | Step | Size |
|---|---|---|
| 0 | GitHub billing fixed; 1.0 approved; 1.0.1 shipped. | — |
| 1 | **Prototype:** both extensions, entitlements, three hard-coded hosts including the test domain, a bare block page. TestFlight on a real phone answers the open questions. | 1–2 days |
| 2 | **Design the page** around what iOS allows (full page, or text plus a button into the app). Write the copy. | 0.5 day |
| 3 | **Full build:** load the core list, set up the on/off and 12-hour cooldown, tear down on refund like today's filter, update widgets and copy, keep Apple's filter as backup or not based on test 3. | 2–3 days |
| 4 | **Docs and privacy:** review notes, privacy policy, listing, App Privacy check, acknowledgements. | 0.5 day |
| 5 | **Test matrix on device** (browsers, repeat visits, cooldown, refund, reinstall), then submit 1.1. | 1 day |

## Risks

- iOS may allow only a plain page with our text, which is less striking for TikTok. The button into the app is the fallback.
- App Review may ask more about a content filter than about today's Apple-only filter. Clear review notes and the test domain help.
- Blocklists have false positives. The core list (both sources must agree) and `never_block.txt` keep that low. Add a way to report a wrongly blocked site, such as a support email link, on the block page.
- Some adult content on mainstream sites (Reddit, X) isn't covered without blocking those sites, which we won't do.
