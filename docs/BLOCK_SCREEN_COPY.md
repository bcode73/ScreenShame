# Block screen copy

Generated from `content/block_lines.json` (revision 1) by `tools/lines/lines.py`. Don't edit this file: edit the JSON, raise its revision, then run `python3 tools/lines/lines.py build`.

Lines for two screens:

- **App blocker block screen**: shown when a blocked app is over its limit. **Built** (from build 114). The lines are built into the app, and the app also downloads newer ones from the website (see below).
- **Adult-site block page**: the 1.1 page from [ADULT_FILTER_PLAN.md](ADULT_FILTER_PLAN.md). **Not built yet.**

## Changing lines without an app update

1. Edit `content/block_lines.json` and raise `revision` by 1.
2. Run `python3 tools/lines/lines.py build`, then commit and push.
3. The website workflow signs the app blocker lines with the `LINES_SIGNING_KEY` secret and publishes them at `/lines/v1.json`.
4. Phones with build 114 or later fetch the file when Doomroast is opened (at most every 6 hours). The app checks the signature and every line, then hands the lines to the block screen. Anything that fails is ignored and the built-in lines stay.

Text only. Apple doesn't allow downloading code, so new features and fixes still need an app update. Never use this to show reviewers one thing and users another.

## Rules

- Each entry is **title / line / button**. Limits: title 25 characters, line 100, button 20. `check` tests every line with real app names and `{count}` up to 120.
- `{count}` is today's number of tries at blocked apps. `{app}` is the blocked app's name, uppercase in titles. Counts reset at midnight.
- Lines never claim a count for one app only, because the count covers every blocked app.
- The line moves one step with each try, so the same line never shows twice in a row.
- When a title with `{app}` or `{count}` runs over the limit, the short title shows instead.
- Clean on purpose: no swearing, no insults about looks or identity. We roast the habit, not the person. The age rating stays as it is.
- Keep other apps' names out of the App Store listing text and keywords. Screenshots may show them the way the app does, as on the block screen and in Top Offenders (decided 2026-12-19). No logos, brand colors or fonts on the block screen.

## App blocker: how a line is picked

1. **Popular apps** (the 11 sets below) use their own lines. From 11 tries on, every other screen uses the general count lines instead, so "OPEN NUMBER 23." still shows up.
2. **Any other app**, first block today: the user's picked style speaks about half the time (the older style lines), the general 1st-open lines the rest.
3. **Any other app**, from the 2nd try: the general lines for that many tries.
4. Websites picked in the blocker use the same lines when the site matches a popular app (tiktok.com gets the TikTok lines). Adult sites keep their own lines and never name the site.

## App blocker: popular apps

### TikTok

**First block today**

- **ONE MORE VIDEO, HUH?** / It's always one more video. It's never one more video. / *Fine, no more*
- **THE FYP CAN WAIT.** / Your For You page will still be weird tomorrow. Promise. / *See you tomorrow*
- **SCROLL'S OVER.** / You've seen enough dances, recipes and strangers' breakups for one day. / *Enough strangers*
- **THE ALGORITHM CAN COPE.** / It'll survive one evening without you. You might even enjoy yours. / *Log off*
- **WAIT FOR IT... NO.** / There's nothing to wait for. {app} is closed for today. / *Not waiting*

**Back 2 to 10 times**

- **YOU AGAIN? GET OUT.** / You closed {app} and opened it again like the ending would change. / *Getting out*
- **PART 2? NO PART 2.** / This isn't a series. There is no part 2. Follow for nothing. / *No part 2*
- **STOP THE SCROLL.** / Your thumb has scrolled the height of a mountain today. Let it rest. / *Rest, thumb*
- **THIS ISN'T A TREND.** / Opening a blocked app over and over is not a trend. Nobody is duetting this. / *Nobody duets this*
- **BRAIN ROT ALERT.** / Your brain asked me to block this. I'm just following orders. / *Fair*

**11 tries or more**

- **{count} TRIES TODAY.** / That's not a habit anymore. That's a personality. / *New personality*
- **YOU'RE THE CONTENT NOW.** / {count} tries and counting. Somebody should film this. Actually, don't. / *Don't film me*
- **THE FOR YOU PAGE ISN'T.** / It was never for you. It was for your screen time. / *Point taken*
- **DOOMSCROLL DENIED.** / {count} tries today. The scroll is over. The doom is optional. / *Skip the doom*
- **LOG OFF, MAIN CHARACTER.** / Main characters go outside sometimes. That's how the plot moves. / *Moving the plot*

### Instagram

**First block today**

- **THEIR STORY CAN WAIT.** / Your ex's story will still be there tomorrow. So will your dignity, if you leave now. / *Keeping dignity*
- **NO MORE REELS.** / You've watched enough strangers' vacations for one day. / *No more reels*
- **EVERYONE'S FINE.** / Their brunch is fine. Their vacation is fine. You'll be fine too, offline. / *Going offline*
- **LET THE FEED STARVE.** / It's eaten enough of your day. Starve it till tomorrow. / *Starving it*
- **STOP COMPARING.** / Those photos took 40 tries and a filter. Your real life doesn't need either. / *Real life it is*

**Back 2 to 10 times**

- **SEEN. NOW LEAVE.** / You've seen everyone's stories. Twice. Some of them three times. / *Leaving*
- **THEY WON'T POST AGAIN.** / Not in the next five minutes, anyway. Stop refreshing. / *Stop refreshing*
- **DON'T DOUBLE TAP THIS.** / There's nothing to like here. Just a locked app and a choice. / *Choosing life*
- **CLOSE FRIENDS: CLOSED.** / Even your close friends list is closed. That's how serious this is. / *That's serious*
- **THE EXPLORE PAGE WON.** / You came for one photo and ended up on a stranger's cat. Twice. / *Not the cat*

**11 tries or more**

- **{count} TRIES. FOR REELS.** / Nobody in those Reels knows you exist. Your bed does. Go there. / *Going to bed*
- **LEFT ON SEEN.** / {app} has left you on seen. Take the hint. / *Hint taken*
- **THIS ISN'T RESEARCH.** / Checking the same profile again doesn't count as research. / *Not research*
- **NO FILTER FIXES THIS.** / {count} tries today. There's no filter for that number. / *No filter*
- **POST THIS. I DARE YOU.** / Screenshot this page and post it. Show everyone what {count} tries looks like. / *Screenshot it*

### YouTube

**First block today**

- **AUTOPLAY IS OVER.** / You came for one video. That was three hours and a documentary about bridges ago. / *No more bridges*
- **SKIP AD? SKIP APP.** / You can skip this app the same way you skip ads. Fast. / *Skipping it*
- **LIKE AND UNSUBSCRIBE.** / From {app}. Just for today. Subscribe to going outside instead. / *Subscribed*
- **NO MORE SHORTS.** / They're short. You've watched four hundred. That's not short anymore. / *Fair point*
- **WATCH LATER. MUCH LATER.** / Add the rest of today to Watch Later. Then actually go live it. / *Watching later*

**Back 2 to 10 times**

- **REWIND? DENIED.** / You can't rewind today. You can only stop wasting the rest of it. / *Stop wasting*
- **THE COMMENTS CAN WAIT.** / Strangers arguing under a cooking video will still be there tomorrow. / *Let them argue*
- **BUFFERING FOREVER.** / {app} is stuck loading. It'll load again tomorrow. Probably. / *See you then*
- **NOT A TUTORIAL.** / There's no tutorial for getting past this. You'd have found it by now. / *Fair enough*
- **RECOMMENDED: SLEEP.** / Based on your watch history, we recommend a nap. And a glass of water. / *Recommended*

**11 tries or more**

- **TRY {count}. STILL NO.** / You've opened {app} more times today than you've opened a window. / *Opening a window*
- **YOU'VE SEEN ENOUGH.** / {count} tries. Enough videos, enough Shorts, enough of this page. / *Enough*
- **SMASH THAT CLOSE BUTTON.** / Like, subscribe, and smash this button. It's the only one that works today. / *Smashing it*
- **THE ALGORITHM IS TIRED.** / Even it doesn't know what to recommend you anymore. Try a walk. / *Trying a walk*
- **END SCREEN.** / This is the end screen. There's no next video. The credits rolled hours ago. / *Roll credits*

### Snapchat

**First block today**

- **YOUR STREAK WILL LIVE.** / Probably. And if it doesn't, it was never a real friendship. / *Risking it*
- **SNAP BACK TO REALITY.** / Reality is the place with no filters and real faces. Try it. / *Snapping back*
- **THE MAP CAN WAIT.** / Everyone's exactly where they were five minutes ago. You checked. / *Stop checking*
- **DISAPPEARING ACT.** / Your messages disappear. So can you. Right now. From {app}. / *Disappearing*
- **NO NEW SNAPS.** / Okay, maybe some. They'll still be there tomorrow, unlike your free time. / *Fair*

**Back 2 to 10 times**

- **STREAK ANXIETY? RELAX.** / It's a number next to a fire emoji. Your sleep is a real number. / *Sleeping*
- **OPENED. CLOSED.** / You opened {app}. I closed it. We can do this all day. / *Please don't*
- **SCREENSHOTTED.** / Just kidding. But imagine if I told everyone you tried again. / *Don't tell*
- **THIS SNAP EXPIRED.** / So did your limit. Both of them, gone for today. / *Gone for today*
- **NOBODY SNAPPED BACK.** / Not in the last two minutes, anyway. Put the phone down. / *Phone down*

**11 tries or more**

- **{count} TRIES TODAY.** / Your number one best friend on {app} is this page now. / *Unfriend this page*
- **STREAK: {count} TRIES.** / Wrong streak, champ. This is the one you should end. / *Ending it*
- **GHOST MODE: ON.** / Go ghost. Not on {app}. In real life, away from the phone. / *Going ghost*
- **CHAT IS DEAD. LEAVE.** / Every chat is quiet. The only one still trying is you. / *Leaving*
- **SNAP OUT OF IT.** / {count} tries. Snap out of it. That's the only snap left today. / *Snapping out*

### X

**First block today**

- **THE TIMELINE IS ON FIRE.** / It always is. It doesn't need you to put it out. / *Let it burn*
- **NOBODY WON THAT ARGUMENT.** / Not you, not them. Nobody ever wins on {app}. Log off. / *Logging off*
- **TRENDING: GOING OUTSIDE.** / It's the only trend nobody's posting about. Be early. / *Be early*
- **YOUR TAKE CAN WAIT.** / The world survived without your hot take for centuries. It'll manage one night. / *It'll manage*
- **DON'T READ THE REPLIES.** / You know what's in there. Nothing good has ever come from the replies. / *Not reading*

**Back 2 to 10 times**

- **STILL ARGUING?** / The stranger you're arguing with logged off an hour ago. Join them. / *Joining them*
- **RATIO'D BY A FILTER.** / A block screen just got more engagement than your last post. / *Ouch*
- **NOT YOUR CIRCUS.** / Whatever's happening on {app} right now, it's not your circus. / *Not my monkeys*
- **THE DISCOURSE CAN WAIT.** / It'll be the same discourse tomorrow, with different names. / *It can wait*
- **REFRESH ALL YOU WANT.** / The feed changes. The answer doesn't. / *Stop refreshing*

**11 tries or more**

- **ENGAGEMENT FARMING?** / {count} tries today. Even the bots log off eventually. / *Logging off*
- **THIS IS YOUR VILLAIN ARC.** / {count} tries at a locked app is how every villain arc starts. / *No villain arc*
- **TOUCH GRASS, NOT POSTS.** / The grass has no replies, no ratio and no bots. / *Touching grass*
- **PLEASE LOG OFF.** / {count} tries. The timeline will burn without you. It always does. / *Letting it burn*
- **COMMUNITY NOTE:** / This person has tried {count} times today. Readers added context. / *Context added*

### Reddit

**First block today**

- **THE THREAD WILL LIVE.** / You don't need 400 more comments from strangers named after snacks. / *Fair*
- **TL;DR: GO OUTSIDE.** / Too long, didn't read: {app} is closed. Go outside. / *Going outside*
- **NO MORE RABBIT HOLES.** / You started on a recipe and ended up reading about shipwrecks. Enough. / *Enough holes*
- **UPVOTE FOR SLEEP.** / This page has one upvote: from your future self. Go to bed. / *Upvoted*
- **EDIT: STILL CLOSED.** / Edit: thanks for the gold, kind stranger. {app} is still closed. / *Kind stranger*

**Back 2 to 10 times**

- **DOWNVOTED.** / Your attempt to open {app} has been downvoted to oblivion. / *Oblivion*
- **THIS IS A REPOST.** / You've tried this already today. Mods, remove this. / *Removed*
- **AM I WRONG FOR THIS?** / For blocking you again? No. You asked me to. Verdict: not wrong. / *Not wrong*
- **SEARCHED IT. NOTHING.** / No subreddit will help you get past this page. Believe me. / *Believing you*
- **LOCKED THREAD.** / This app has been locked by the mods. The mods are me. / *Respect the mods*

**11 tries or more**

- **{count} TRIES. KARMA: ZERO.** / You don't get karma for this. Not even the internet kind. / *No karma* (short title: KARMA: ZERO.)
- **THIS IS A RABBIT HOLE.** / You're {count} tries deep and the bottom is this page. / *Climbing out*
- **BANNED UNTIL MIDNIGHT.** / You've been temporarily banned from {app}. Reason: {count} tries. / *Accept the ban*
- **ASK ME ANYTHING.** / Q: Can I open {app}? A: No. Q: What about now? A: Still no. / *Thanks, OP*
- **UPDATE: STILL NO.** / Update for everyone following: it's {count} tries now. Still no. / *Update noted*

### Facebook

**First block today**

- **NOT THE COMMENTS AGAIN.** / Your aunt is arguing with a stranger about soup. You don't need to watch. / *Leave the aunt*
- **MARKETPLACE IS CLOSED.** / That couch will still be pending tomorrow. They always are. / *Still pending*
- **NO NEW MEMORIES TODAY.** / Make some in real life. {app} can remind you in a year. / *Making memories*
- **YOU'RE NOT MISSING OUT.** / It's a birthday you forgot and a recipe you'll never cook. / *Not missing out*
- **POKE? NO.** / Nobody's poked anyone since 2012. Put the phone down. / *Phone down*

**Back 2 to 10 times**

- **IT'S COMPLICATED.** / Your relationship status with {app} today: it's complicated. Mostly closed. / *It's complicated*
- **THE GROUP CAN WAIT.** / The neighborhood group will still be arguing about parking tomorrow. / *Parking can wait*
- **YOU'VE BEEN UNFRIENDED.** / By {app}. Just for today. Don't take it personally. / *Not personal*
- **SEE MORE? SEE LESS.** / You tapped See more on every post today. Now see less. / *Seeing less*
- **UNCLE'S POST CAN WAIT.** / Whatever he shared, it was a scam, a fake quote or both. / *Probably both*

**11 tries or more**

- **EVEN GRANDMA LOGGED OFF.** / {count} tries today. Grandma logged off hours ago. Be like grandma. / *Be like grandma*
- **STATUS: STILL BLOCKED.** / Feeling: determined. Location: the same locked app. Again. / *Update status*
- **THIS ISN'T 2009.** / Nobody's farming on here anymore. Go plant something real. / *Planting*
- **THE FEED HAS NO END.** / It goes forever. Your evening doesn't. {count} tries is plenty. / *Plenty*
- **MEMORY UNLOCKED.** / A year from now, {app} will remind you of this. Make it a better memory. / *Better memory*

### Streaming apps (Netflix, Disney+, Prime Video, Max, Hulu)

**First block today**

- **ARE YOU STILL WATCHING?** / Yes, we noticed. That's the problem. / *Caught*
- **NEXT EPISODE: TOMORROW.** / The cliffhanger will survive the night. So will you. / *I'll survive*
- **THE SEASON CAN WAIT.** / You don't need to finish it tonight. It's not going anywhere. / *It can wait*
- **JUST ONE EPISODE? NO.** / It's never just one episode. We've seen your history. / *Busted*
- **SPOILER: YOU'RE DONE.** / The plot twist is that {app} is closed until tomorrow. / *Plot twist*

**Back 2 to 10 times**

- **SKIP INTRO? SKIP APP.** / You skip intros to save time. Save some more. Close it. / *Saving time*
- **BINGE DENIED.** / You've watched enough for one day. The characters need rest too. / *They need rest*
- **THIS ISN'T A CLIFFHANGER.** / It's a block screen. The ending is you going to bed. / *Going to bed*
- **STILL SCROLLING THE MENU?** / You spent 20 minutes choosing and watched nothing. Now do it for free. / *Watching nothing*
- **THE COUCH WANTS A BREAK.** / It's been holding you up all day. Give it the night off. / *Couch's night off*

**11 tries or more**

- **{count} TRIES. SEASON FINALE.** / This is the finale. There is no next season. Go to sleep. / *Sleeping* (short title: SEASON FINALE.)
- **YOU'RE THE SHOW NOW.** / Someone trying {count} times to get back in. It's a reality show. It's bad. / *Cancel it*
- **WATCH YOUR LIFE INSTEAD.** / It's live, it's not scripted, and you're the lead. / *Starring me*
- **TOO MANY EPISODES.** / {count} tries to get back in. Even the show is worried about you. / *Fine, I'm done*
- **STREAMING: UNAVAILABLE.** / In your region. Your region is this couch, until tomorrow. / *Region locked*

### Games

**First block today**

- **GAME OVER.** / No extra lives. No continues. Your thumb is benched for today. / *Benched*
- **NO MORE LIVES.** / You're out of lives. These ones refill at midnight. / *Out of lives*
- **LEVEL COMPLETE: LIMIT.** / You beat today's limit. Reward: nothing. Go outside. / *Claim nothing*
- **PAUSED. FOR TODAY.** / {app} is paused till tomorrow. Real life doesn't have a pause button. / *Unpausing life*
- **ONE MORE LEVEL? NO.** / It's always one more level. Then it's 2am. / *No more levels*

**Back 2 to 10 times**

- **RESPAWN DENIED.** / You can't respawn here. Not today. / *Accept defeat*
- **RAGE QUIT? GOOD.** / Quit {app} for today. That's the only move that wins. / *Winning move*
- **THIS BOSS IS UNBEATABLE.** / The boss is me. I have infinite health and no weak spots. / *I give up*
- **NO CHEAT CODES.** / There's no code that gets you past this page. Believe me. / *No cheats then*
- **YOUR ENERGY IS EMPTY.** / Not in the game. In real life. Recharge with sleep, not gems. / *Recharging*

**11 tries or more**

- **{count} TRIES. HIGH SCORE.** / A high score in trying to open a game you can't open. Legendary. Sad. / *Legendary* (short title: NEW HIGH SCORE.)
- **HARD MODE: YOUR LIFE.** / Real life is the hardest game there is. Go play that for a bit. / *Playing life*
- **SPEEDRUN FAILED.** / Speedrun of getting back into a locked game: {count} tries, zero wins. / *Zero wins*
- **SAVE AND QUIT.** / Your progress is saved. Your day isn't, unless you quit now. / *Saving my day*
- **THE GAME WON.** / It played you {count} times today. Time to log out and level up. / *Leveling up*

### Dating apps (Tinder, Hinge, Bumble)

**First block today**

- **STOP SWIPING.** / Your soulmate isn't on card 400. Go outside, they might be there. / *Going outside*
- **NO NEW MATCHES.** / Okay, there might be. They'll still be there tomorrow. / *Tomorrow then*
- **SWIPE LEFT ON THIS.** / On {app}, for today. You've swiped enough to power a small city. / *Swiped left*
- **THEY'LL TEXT BACK.** / Or they won't. Either way, staring at {app} doesn't change it. / *Stop staring*
- **IT'S A MATCH: NO.** / You and {app} are not a match tonight. It's not you. It's the limit. / *It's the limit*

**Back 2 to 10 times**

- **PLAYING HARD TO GET.** / Be the one who's hard to reach tonight. It's attractive. / *Hard to get*
- **UNMATCHED.** / {app} has unmatched you for the day. It happens to the best of us. / *It happens*
- **BIO SAYS ADVENTUROUS.** / Prove it. Go somewhere that isn't {app}. / *Proving it*
- **THE NEXT ONE ISN'T IT.** / Neither is the one after that. Put the phone down. / *Phone down*
- **LOVE CAN WAIT.** / Till tomorrow, at least. Love is patient. Be like love. / *Being patient*

**11 tries or more**

- **{count} TRIES. ROMANTIC.** / Not really. But it is committed. Shame it's to an app. / *Committed*
- **RED FLAG: YOU.** / Trying {count} times in one day is a red flag. Sorry. / *Red flag noted*
- **YOU'RE GIVING DESPERATE.** / {count} tries. Nobody's ever been charmed by this. Close it. / *Not desperate*
- **THE SPARK IS GONE.** / Between you and {app}, at least for today. Time to move on. / *Moving on*
- **TRY MEETING PEOPLE.** / In person. With faces. It's how your parents did it. / *Old school*

### Shopping apps (Amazon, Temu, SHEIN, eBay)

**First block today**

- **PUT THE CART DOWN.** / You don't need it. Your bank account agrees. / *Cart down*
- **YOU DON'T NEED IT.** / Whatever it is, you lived without it until five minutes ago. / *Lived without it*
- **CHECKOUT IS CLOSED.** / Your wallet asked for a day off. I said yes. / *Day off, wallet*
- **ADDED TO CART: NOTHING.** / That's the best deal you'll get all day. / *Best deal*
- **FREE SHIPPING ISN'T FREE.** / It costs your time, your money and your hallway space. / *Fair point*

**Back 2 to 10 times**

- **THE SALE ISN'T ENDING.** / It says it ends today. It said that yesterday too. / *Classic*
- **STOP BROWSING.** / Looking without buying still costs you an evening. / *Done browsing*
- **NO MORE GADGETS.** / The last one is still in the box. Use that first. / *Opening the box*
- **WISHLIST, NOT CART.** / Put it on the wishlist and wait a week. You won't want it. / *Wishlisting it*
- **DELIVERY: NEVER.** / Nothing new is arriving today because nothing new is being bought. / *Fair*

**11 tries or more**

- **{count} TRIES. FOR STUFF.** / You've tried harder to shop today than to save. Interesting. / *Saving instead*
- **YOUR BANK SAYS THANKS.** / It doesn't usually get a day off. Let it enjoy this. / *You're welcome*
- **ADD TO CART: SLEEP.** / It's free, there's no shipping and you'll love it. / *Adding sleep*
- **RETAIL THERAPY: NO.** / Try actual therapy, or a walk. Both have better returns. / *Better returns*
- **BUYER'S REMORSE: SKIPPED.** / You're welcome. This page just saved you money. Again. / *Thank you*

## App blocker: general lines, by tries today

### 1st open

- **TIME'S UP.** / {app} had its turn today. It ate well. The kitchen's closed. / *Kitchen's closed*
- **THAT'S YOUR LIMIT.** / You set the limit. You hit the limit. Now respect the limit. / *Respect*
- **{app} IS CLOSED.** / Come back tomorrow. It'll still be there. It always is. / *See you tomorrow* (short title: IT'S CLOSED.)
- **NOT TODAY.** / {app} is shut for the day. Go be a person for a bit. / *Being a person*
- **THAT'S ENOUGH {app}.** / You've seen enough for one day. Your brain asked for a refund. / *Refund approved* (short title: THAT'S ENOUGH.)

### 2nd open

- **YOU AGAIN? GET OUT.** / You just left and came straight back. We all saw it. / *Leaving*
- **IT'S STILL CLOSED.** / Nothing's changed since your last try. Except your dignity, slightly. / *Fair*
- **MISSED IT ALREADY?** / You and {app} need some space. This is the space. / *Giving space*
- **BACK SO SOON?** / {app} isn't going anywhere. Neither are you, apparently. / *I'm going*
- **SAME DOOR. STILL LOCKED.** / Still {app}. Still no. Still you, apparently. / *Still no*

### 3rd open

- **THREE TIMES? WOW.** / If you texted your friends this often they'd think something was wrong. / *Texting friends*
- **IT MISSES YOU TOO.** / Kidding. {app} doesn't miss you. It has plenty of other people to distract. / *Ouch*
- **THIS IS A PATTERN.** / Three tries today. Your thumb has a mind of its own. / *Sit, thumb*
- **PUT IT DOWN.** / Phone down. Hands where I can see them. / *Hands up*
- **THE AUDACITY. AGAIN.** / You knew it was locked. You opened it anyway. Iconic, but no. / *Iconic*

### 4-5 opens

- **IT LEFT THE CHAT.** / {app} has left the chat. Leave it on read. / *Left on read*
- **THIS IS EMBARRASSING.** / For you. {app} doesn't even know you're here. / *Painful*
- **I'VE SEEN THIS BEFORE.** / {count} times today. I'm starting to recognize your thumbprint. / *Stop watching me*
- **TOUCH GRASS, PLEASE.** / Your grass misses you more than {app} does. / *Touching grass*
- **THE ANSWER IS STILL NO.** / It's been no since the first try. It'll be no on the fiftieth. / *Got it*

### 6-10 opens

- **PUT IT ON YOUR RESUME.** / Skills: trying a locked app {count} times in one day. Hire me. / *Not on my resume*
- **THIS IS WILD.** / {app} isn't even that good today. Trust me, I checked. / *Trusting you*
- **YOU'RE ON A LEASH.** / {app} has you on a leash and the leash is your thumb. / *Off the leash*
- **GO OUTSIDE. I'LL WAIT.** / The sky is free, has no ads and updates every minute. / *Going outside*
- **YOUR EYES ARE TIRED.** / Your battery's crying. Your eyes are crying. {app} is fine. / *Resting eyes*

### 11-20 opens

- **OPEN NUMBER {count}.** / I'd be impressed if it wasn't so sad. It's a bit sad. / *It's sad*
- **YOU NEED A HOBBY.** / Knitting. Running. Arguing about sports. Anything except opening {app} again. / *Picking a hobby*
- **I'M TELLING YOUR MOM.** / She'll want to know why you tried {count} times today. Prepare an answer. / *Please don't*
- **THIS IS A RELATIONSHIP.** / You and {app}. It's toxic. Everyone can see it except you. / *Breaking up*
- **MISSION FAILED. AGAIN.** / Mission: open a locked app {count} times. Status: failed every single time. / *Abort mission*

### 21-30 opens

- **I'M GENUINELY TIRED.** / I've blocked you {count} times today. I don't even get paid. / *Sorry, blocker*
- **HOSTAGE SITUATION.** / {app} has your thumb. Release the phone slowly and nobody gets hurt. / *Releasing*
- **WORLD RECORD ATTEMPT?** / {count} tries at a locked app. The record people still haven't called back. / *No record*
- **YOUR THUMB IS POSSESSED.** / Someone check on your thumb. It keeps opening {app} on its own. / *Thumb, stop*
- **WE'RE PAST FUNNY NOW.** / This stopped being a joke around try fifteen. Now it's a documentary. / *Cut the camera*

### 31-49 opens

- **I'M FILING A COMPLAINT.** / To who? Doesn't matter. {count} opens. Someone needs to know. / *File it*
- **ARE YOU OKAY? REALLY?** / Real question. {count} tries at a locked app is a lot. Phone down, water up. / *Water up*
- **THIS IS YOUR LIFE NOW?** / Tap. Blocked. Sigh. Repeat. There are better loops, like actual laps. / *Running laps*
- **THE DOCUMENTARY.** / Title: The Person Who Tried {count} Times. Streaming nowhere, thankfully. / *Cancel the show*
- **{app} IS EMBARRASSED.** / Even {app} thinks this is a lot, and it wanted your attention. / *Wow* (short title: IT'S EMBARRASSED.)

### 50+ opens

- **FIFTY. FIVE. ZERO.** / Congratulations. You've unlocked absolutely nothing. / *Worth it?*
- **I GIVE UP. KIDDING.** / I never give up. That's the difference between us today. / *Brutal*
- **HALL OF SHAME: YOU.** / {count} tries. You're the first name on the wall. Nobody else came close. / *Take a bow*
- **YOUR PHONE NEEDS A NAP.** / After today, it deserves one. Somewhere quiet, with no {app}. / *Nap time*
- **GO TO SLEEP. PLEASE.** / {app} reopens tomorrow. You'll survive till then. Probably. / *I'll survive*

## Adult-site block page (1.1, not built)

Never name the site. Between midnight and 5am, the late-night lines show for the first 10 tries. From 11 tries on, the count tiers win.

### 1st attempt

- **BROOOOO. NO.** / Of all the tabs you could open, you picked this one. Bold. Wrong, but bold. / *Fair enough*
- **CAUGHT IN 4K.** / Your phone saw that. I saw that. We're both a little disappointed. / *I'll leave*
- **NOT TODAY, CHAMP.** / You set this filter yourself. Past you saw this coming and said absolutely not. / *Thanks, past me*
- **PUT THE PHONE DOWN.** / Drink some water. Text your mom. Do literally anything else. / *Fine*
- **NICE TRY, DETECTIVE.** / You found the website. Unfortunately, I found you first. / *Busted*

### 2nd attempt

- **AGAIN? SERIOUSLY?** / Twice in one day. The filter didn't change its mind in the last five minutes. / *Okay, okay*
- **SEQUEL NOBODY ASKED FOR.** / Same page. Same ending. Worse reviews. / *Roll credits*
- **WE JUST DID THIS.** / This isn't déjà vu. It's just you, at the same locked door, again. / *My bad*
- **STILL NO.** / Refreshing won't help. Incognito won't help. Nothing will help. / *Understood*
- **ROUND TWO, SAME LOSS.** / You lost round one. You're losing round two. I'm undefeated. / *No rematch*

### 3rd attempt

- **THIRD TIME? REALLY?** / Third time lucky is a saying. It's not a strategy. / *Back to life*
- **THREE STRIKES.** / In baseball you'd be out. Here you're just embarrassing yourself. / *I'm out*
- **OKAY, I'M WORRIED.** / Three tries. You good? Blink twice if your thumb is acting on its own. / *Blink blink*
- **THE AUDACITY.** / Third attempt and you still walked in expecting a different answer. / *Leaving now*
- **WHO HURT YOU?** / Genuinely asking. Three tries is a lot for one day. / *Nobody. Bye.*

### 4-5 attempts

- **YOU AGAIN? GET OUT.** / I've seen your thumb more times today than your mom has seen your face. / *Getting out*
- **THIS IS A WALL.** / You keep walking into it like it's going to turn into a door. It won't. / *Turn around*
- **THE COMMITMENT IS WILD.** / If you put this energy into the gym you'd have abs by now. / *Gym it is*
- **TELLING THE GROUP CHAT.** / Relax, I'm joking. But picture their faces. Now close the tab. / *Please don't*
- **SAME ANSWER, CHIEF.** / {count} tries. The answer has been no every single time. Spot the pattern. / *Pattern spotted*

### 6-10 attempts

- **THIS IS A HABIT NOW.** / You're closer to ten tries than to zero. Sit with that for a second. / *Sitting with it*
- **THIS IS A CRY FOR HELP.** / The help is for me. I'm a filter and I'm exhausted. / *Sorry, filter*
- **GO TOUCH GRASS. NOW.** / Real grass. Outside. The green stuff that doesn't need Wi-Fi. / *Finding grass*
- **LOCKED. STILL LOCKED.** / I'm not a vending machine. Tapping harder won't make anything drop. / *Stop tapping*
- **YOUR THUMB NEEDS REHAB.** / It keeps typing that on its own. Someone should check on it. / *Bye, thumb*

### 11-20 attempts

- **ATTEMPT NUMBER {count}.** / I'm not even mad. I'm impressed. Concerned, but impressed. / *Thanks?*
- **THIS IS A FULL-TIME JOB.** / You've put more hours into this locked door than into your actual job. / *Clocking out*
- **I'M CALLING YOUR MOM.** / I don't have her number. But I will find it. / *Not my mom*
- **SPEEDRUNNING REGRET.** / You're making great time. Wrong direction, but great time. / *Pause the run*
- **THE FILTER WON'T BLINK.** / {count} tries today. I'm a list of websites. I have nowhere else to be. / *You win*

### 21-30 attempts

- **I'M BEGGING YOU.** / {count} tries. Read a book. Call a friend. Stare at a wall. Anything. / *Staring at wall*
- **THIS IS NOT A GAME.** / But if it was, you'd be losing badly. Game over. Insert dignity. / *Insert dignity*
- **OKAY THIS IS SAD NOW.** / Funny at five. Concerning at ten. At {count} I'm just sad for both of us. / *Me too*
- **YOUR PHONE NEEDS A BREAK.** / It's been through a lot today. Put it face down and let it heal. / *Face down*
- **NO. NO. NO. NO. NO.** / I'd say no {count} times but I'm saving my breath for tomorrow. / *Save your breath*

### 31-49 attempts

- **I'M QUITTING THIS JOB.** / Resignation filed. Effective immediately. Still blocking you though. / *Respect*
- **THIS DOOR DOESN'T OPEN.** / You've knocked {count} times. It's not opening. It was never opening. / *Never opening*
- **DOCUMENTARY MATERIAL.** / Somewhere a film crew just started following you. Episode {count}. / *No comment*
- **GENUINELY, GO TO BED.** / Or go outside. Or go anywhere. The internet will survive without you. / *Going*
- **{count}. FROM ONE PHONE.** / Scientists would like a word. So would your screen time. / *No more*

### 50+ attempts

- **FIFTY. FIVE. ZERO.** / You've unlocked a secret ending. It's this page. Forever. / *Accept fate*
- **I'VE SEEN EVERYTHING.** / I'm a blocklist. I've seen a lot. Today you outdid all of it. / *Okay, legend*
- **LEGEND STATUS: TRAGIC.** / {count} tries. If this was a sport you'd be in the Hall of Fame. Of Shame. / *Hall of Shame*
- **I'M JUST A LIST.** / I'm a list of websites and even I need a break from you. / *Fair*
- **THE PHONE IS FINE. YOU?** / Seriously, check on yourself. Then close this. Then maybe sleep. / *Checking in*

### After midnight (midnight to 5am, first 10 tries)

- **IT'S PAST MIDNIGHT.** / Nothing good happens on a phone after midnight. You're the proof. / *Going to sleep*
- **GO TO SLEEP.** / Future you has a 9am and they're begging you right now. / *Sleeping now*
- **THE MOON IS JUDGING YOU.** / Everyone's asleep. Your mom's asleep. The filter's awake. The filter's always awake. / *Goodnight*
- **NIGHT SHIFT? DENIED.** / Midnight you makes terrible decisions. Morning you will thank me. / *Lights out*
- **CLOSE YOUR EYES.** / Phone down, eyes shut, see you at breakfast. / *Goodnight*
