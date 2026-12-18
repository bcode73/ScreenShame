import Foundation

/// The block screen's words for apps over their limit, and for sites picked in the blocker.
///
/// Popular apps get lines of their own in three stages: the first block of the day, coming
/// back 2 to 10 times, and 11 tries or more (where every other screen counts the tries
/// instead). Every other app gets general lines that get more desperate with each try that
/// day, in tiers up to 50+. For an app without its own lines, the first block of the day
/// uses the picked style about half the time.
///
/// Placeholders: `{app}` the app's name (uppercase in titles), `{count}` today's tries.
/// The same copy is in docs/BLOCK_SCREEN_COPY.md. Titles stay within 25 characters, lines
/// within 100 and buttons within 20.
enum ShieldLines {

    struct Line: Equatable {
        let title: String
        let text: String
        let button: String
        /// Used instead of `title` when the filled-in title runs past `maxTitle`.
        let shortTitle: String?

        init(_ title: String, _ text: String, _ button: String, short: String? = nil) {
            self.title = title
            self.text = text
            self.button = button
            self.shortTitle = short
        }
    }

    /// What the block screen shows.
    struct Screen: Equatable {
        let title: String
        let subtitle: String
        let button: String
    }

    static let maxTitle = 25

    /// Apps with lines of their own.
    enum App: CaseIterable {
        case tiktok, instagram, youtube, snapchat, x, reddit, facebook, streaming, games, dating, shopping

        init?(_ kind: AppRoast.Kind?) {
            switch kind {
            case .tiktok: self = .tiktok
            case .instagram: self = .instagram
            case .youtube: self = .youtube
            case .snapchat: self = .snapchat
            case .x: self = .x
            case .reddit: self = .reddit
            case .facebook: self = .facebook
            case .streaming: self = .streaming
            case .games: self = .games
            case .dating: self = .dating
            case .shopping: self = .shopping
            default: return nil
            }
        }
    }

    /// The first block of the day, coming back 2 to 10 times, then 11 tries or more.
    enum Stage: CaseIterable {
        case first, back, deep

        init(attempt: Int) {
            switch attempt {
            case ...1: self = .first
            case 2...10: self = .back
            default: self = .deep
            }
        }
    }

    /// The block screen for one app or site.
    /// - Parameters:
    ///   - appName: the name iOS gives the shield; nil or empty reads as "this app".
    ///   - kind: what the app is, from its bundle ID or name. Nil for anything else.
    ///   - attempt: today's try number, starting at 1.
    ///   - salt: varies the pick between apps. Use `salt(for:)` so it stays the same per app.
    static func screen(
        persona: Persona,
        limitMinutes: Int,
        appName: String?,
        kind: AppRoast.Kind?,
        attempt: Int,
        date: Date = .now,
        salt: Int = 0
    ) -> Screen {
        let attempt = max(1, attempt)
        let name = displayName(appName)
        let day = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        // Moves one step per try, so the same line never shows twice in a row.
        let seed = day &* 31 &+ salt &+ attempt

        let line: Line
        if let app = App(kind) {
            let stage = Stage(attempt: attempt)
            line = stage == .deep && attempt % 2 == 0
                ? pick(general(attempt: attempt), seed: seed)
                : pick(lines(for: app, stage: stage), seed: seed)
        } else if attempt == 1, seed % 2 == 0 {
            // Unknown app, first block today: the picked style speaks.
            return Screen(
                title: RoastEngine.shieldTitle(persona: persona, date: date, salt: salt, attempt: 1),
                subtitle: RoastEngine.shieldSubtitle(
                    persona: persona, limitMinutes: limitMinutes, appName: name, attempt: 1, date: date, salt: salt
                ),
                button: RoastEngine.shieldButton(attempt: 1)
            )
        } else {
            line = pick(general(attempt: attempt), seed: seed)
        }
        return fill(line, name: name, count: attempt)
    }

    /// A stable number from 0 to 96 for an app or site name. `hashValue` changes every
    /// time the extension starts, which could swap the line while the screen is showing.
    static func salt(for name: String?) -> Int {
        var hash: UInt32 = 2_166_136_261
        for byte in (name ?? "").utf8 {
            hash = (hash ^ UInt32(byte)) &* 16_777_619
        }
        return Int(hash % 97)
    }

    static func displayName(_ name: String?) -> String {
        let trimmed = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "this app" : trimmed
    }

    static func fill(_ line: Line, name: String, count: Int) -> Screen {
        func apply(_ text: String, upper: Bool) -> String {
            text.replacingOccurrences(of: "{app}", with: upper ? name.uppercased() : name)
                .replacingOccurrences(of: "{count}", with: "\(count)")
        }
        var title = apply(line.title, upper: true)
        if title.count > maxTitle, let short = line.shortTitle {
            title = apply(short, upper: true)
        }
        return Screen(title: title, subtitle: apply(line.text, upper: false), button: apply(line.button, upper: false))
    }

    private static func pick(_ pool: [Line], seed: Int) -> Line {
        pool[((seed % pool.count) + pool.count) % pool.count]
    }

    // MARK: - General lines, by tries today

    static func general(attempt: Int) -> [Line] {
        generalTiers[generalTier(attempt: attempt)]
    }

    /// 1, 2, 3, 4 to 5, 6 to 10, 11 to 20, 21 to 30, 31 to 49, 50 and up.
    static func generalTier(attempt: Int) -> Int {
        switch attempt {
        case ...1: 0
        case 2: 1
        case 3: 2
        case 4...5: 3
        case 6...10: 4
        case 11...20: 5
        case 21...30: 6
        case 31...49: 7
        default: 8
        }
    }

    static let generalTiers: [[Line]] = [
        // 1
        [
            Line("TIME'S UP.", "{app} had its turn today. It ate well. The kitchen's closed.", "Kitchen's closed"),
            Line("THAT'S YOUR LIMIT.", "You set the limit. You hit the limit. Now respect the limit.", "Respect"),
            Line("{app} IS CLOSED.", "Come back tomorrow. It'll still be there. It always is.", "See you tomorrow", short: "IT'S CLOSED."),
            Line("NOT TODAY.", "{app} is shut for the day. Go be a person for a bit.", "Being a person"),
            Line("THAT'S ENOUGH {app}.", "You've seen enough for one day. Your brain asked for a refund.", "Refund approved", short: "THAT'S ENOUGH."),
        ],
        // 2
        [
            Line("YOU AGAIN? GET OUT.", "You just left and came straight back. We all saw it.", "Leaving"),
            Line("IT'S STILL CLOSED.", "Nothing's changed since your last try. Except your dignity, slightly.", "Fair"),
            Line("MISSED IT ALREADY?", "You and {app} need some space. This is the space.", "Giving space"),
            Line("BACK SO SOON?", "{app} isn't going anywhere. Neither are you, apparently.", "I'm going"),
            Line("SAME DOOR. STILL LOCKED.", "Still {app}. Still no. Still you, apparently.", "Still no"),
        ],
        // 3
        [
            Line("THREE TIMES? WOW.", "If you texted your friends this often they'd think something was wrong.", "Texting friends"),
            Line("IT MISSES YOU TOO.", "Kidding. {app} doesn't miss you. It has plenty of other people to distract.", "Ouch"),
            Line("THIS IS A PATTERN.", "Three tries today. Your thumb has a mind of its own.", "Sit, thumb"),
            Line("PUT IT DOWN.", "Phone down. Hands where I can see them.", "Hands up"),
            Line("THE AUDACITY. AGAIN.", "You knew it was locked. You opened it anyway. Iconic, but no.", "Iconic"),
        ],
        // 4-5
        [
            Line("IT LEFT THE CHAT.", "{app} has left the chat. Leave it on read.", "Left on read"),
            Line("THIS IS EMBARRASSING.", "For you. {app} doesn't even know you're here.", "Painful"),
            Line("I'VE SEEN THIS BEFORE.", "{count} times today. I'm starting to recognize your thumbprint.", "Stop watching me"),
            Line("TOUCH GRASS, PLEASE.", "Your grass misses you more than {app} does.", "Touching grass"),
            Line("THE ANSWER IS STILL NO.", "It's been no since the first try. It'll be no on the fiftieth.", "Got it"),
        ],
        // 6-10
        [
            Line("PUT IT ON YOUR RESUME.", "Skills: trying a locked app {count} times in one day. Hire me.", "Not on my resume"),
            Line("THIS IS WILD.", "{app} isn't even that good today. Trust me, I checked.", "Trusting you"),
            Line("YOU'RE ON A LEASH.", "{app} has you on a leash and the leash is your thumb.", "Off the leash"),
            Line("GO OUTSIDE. I'LL WAIT.", "The sky is free, has no ads and updates every minute.", "Going outside"),
            Line("YOUR EYES ARE TIRED.", "Your battery's crying. Your eyes are crying. {app} is fine.", "Resting eyes"),
        ],
        // 11-20
        [
            Line("OPEN NUMBER {count}.", "I'd be impressed if it wasn't so sad. It's a bit sad.", "It's sad"),
            Line("YOU NEED A HOBBY.", "Knitting. Running. Arguing about sports. Anything except opening {app} again.", "Picking a hobby"),
            Line("I'M TELLING YOUR MOM.", "She'll want to know why you tried {count} times today. Prepare an answer.", "Please don't"),
            Line("THIS IS A RELATIONSHIP.", "You and {app}. It's toxic. Everyone can see it except you.", "Breaking up"),
            Line("MISSION FAILED. AGAIN.", "Mission: open a locked app {count} times. Status: failed every single time.", "Abort mission"),
        ],
        // 21-30
        [
            Line("I'M GENUINELY TIRED.", "I've blocked you {count} times today. I don't even get paid.", "Sorry, blocker"),
            Line("HOSTAGE SITUATION.", "{app} has your thumb. Release the phone slowly and nobody gets hurt.", "Releasing"),
            Line("WORLD RECORD ATTEMPT?", "{count} tries at a locked app. The record people still haven't called back.", "No record"),
            Line("YOUR THUMB IS POSSESSED.", "Someone check on your thumb. It keeps opening {app} on its own.", "Thumb, stop"),
            Line("WE'RE PAST FUNNY NOW.", "This stopped being a joke around try fifteen. Now it's a documentary.", "Cut the camera"),
        ],
        // 31-49
        [
            Line("I'M FILING A COMPLAINT.", "To who? Doesn't matter. {count} opens. Someone needs to know.", "File it"),
            Line("ARE YOU OKAY? REALLY?", "Real question. {count} tries at a locked app is a lot. Phone down, water up.", "Water up"),
            Line("THIS IS YOUR LIFE NOW?", "Tap. Blocked. Sigh. Repeat. There are better loops, like actual laps.", "Running laps"),
            Line("THE DOCUMENTARY.", "Title: The Person Who Tried {count} Times. Streaming nowhere, thankfully.", "Cancel the show"),
            Line("{app} IS EMBARRASSED.", "Even {app} thinks this is a lot, and it wanted your attention.", "Wow", short: "IT'S EMBARRASSED."),
        ],
        // 50+
        [
            Line("FIFTY. FIVE. ZERO.", "Congratulations. You've unlocked absolutely nothing.", "Worth it?"),
            Line("I GIVE UP. KIDDING.", "I never give up. That's the difference between us today.", "Brutal"),
            Line("HALL OF SHAME: YOU.", "{count} tries. You're the first name on the wall. Nobody else came close.", "Take a bow"),
            Line("YOUR PHONE NEEDS A NAP.", "After today, it deserves one. Somewhere quiet, with no {app}.", "Nap time"),
            Line("GO TO SLEEP. PLEASE.", "{app} reopens tomorrow. You'll survive till then. Probably.", "I'll survive"),
        ],
    ]

    // MARK: - Popular apps

    static func lines(for app: App, stage: Stage) -> [Line] {
        let set: [Stage: [Line]]
        switch app {
        case .tiktok: set = tiktok
        case .instagram: set = instagram
        case .youtube: set = youtube
        case .snapchat: set = snapchat
        case .x: set = x
        case .reddit: set = reddit
        case .facebook: set = facebook
        case .streaming: set = streaming
        case .games: set = games
        case .dating: set = dating
        case .shopping: set = shopping
        }
        return set[stage] ?? []
    }

    /// TikTok.
    private static let tiktok: [Stage: [Line]] = [
        .first: [
            Line("ONE MORE VIDEO, HUH?", "It's always one more video. It's never one more video.", "Fine, no more"),
            Line("THE FYP CAN WAIT.", "Your For You page will still be weird tomorrow. Promise.", "See you tomorrow"),
            Line("SCROLL'S OVER.", "You've seen enough dances, recipes and strangers' breakups for one day.", "Enough strangers"),
            Line("THE ALGORITHM CAN COPE.", "It'll survive one evening without you. You might even enjoy yours.", "Log off"),
            Line("WAIT FOR IT... NO.", "There's nothing to wait for. {app} is closed for today.", "Not waiting"),
        ],
        .back: [
            Line("YOU AGAIN? GET OUT.", "You closed {app} and opened it again like the ending would change.", "Getting out"),
            Line("PART 2? NO PART 2.", "This isn't a series. There is no part 2. Follow for nothing.", "No part 2"),
            Line("STOP THE SCROLL.", "Your thumb has scrolled the height of a mountain today. Let it rest.", "Rest, thumb"),
            Line("THIS ISN'T A TREND.", "Opening a blocked app over and over is not a trend. Nobody is duetting this.", "Nobody duets this"),
            Line("BRAIN ROT ALERT.", "Your brain asked me to block this. I'm just following orders.", "Fair"),
        ],
        .deep: [
            Line("{count} TRIES TODAY.", "That's not a habit anymore. That's a personality.", "New personality"),
            Line("YOU'RE THE CONTENT NOW.", "{count} tries and counting. Somebody should film this. Actually, don't.", "Don't film me"),
            Line("THE FOR YOU PAGE ISN'T.", "It was never for you. It was for your screen time.", "Point taken"),
            Line("DOOMSCROLL DENIED.", "{count} tries today. The scroll is over. The doom is optional.", "Skip the doom"),
            Line("LOG OFF, MAIN CHARACTER.", "Main characters go outside sometimes. That's how the plot moves.", "Moving the plot"),
        ],
    ]

    /// Instagram.
    private static let instagram: [Stage: [Line]] = [
        .first: [
            Line("THEIR STORY CAN WAIT.", "Your ex's story will still be there tomorrow. So will your dignity, if you leave now.", "Keeping dignity"),
            Line("NO MORE REELS.", "You've watched enough strangers' vacations for one day.", "No more reels"),
            Line("EVERYONE'S FINE.", "Their brunch is fine. Their vacation is fine. You'll be fine too, offline.", "Going offline"),
            Line("LET THE FEED STARVE.", "It's eaten enough of your day. Starve it till tomorrow.", "Starving it"),
            Line("STOP COMPARING.", "Those photos took 40 tries and a filter. Your real life doesn't need either.", "Real life it is"),
        ],
        .back: [
            Line("SEEN. NOW LEAVE.", "You've seen everyone's stories. Twice. Some of them three times.", "Leaving"),
            Line("THEY WON'T POST AGAIN.", "Not in the next five minutes, anyway. Stop refreshing.", "Stop refreshing"),
            Line("DON'T DOUBLE TAP THIS.", "There's nothing to like here. Just a locked app and a choice.", "Choosing life"),
            Line("CLOSE FRIENDS: CLOSED.", "Even your close friends list is closed. That's how serious this is.", "That's serious"),
            Line("THE EXPLORE PAGE WON.", "You came for one photo and ended up on a stranger's cat. Twice.", "Not the cat"),
        ],
        .deep: [
            Line("{count} TRIES. FOR REELS.", "Nobody in those Reels knows you exist. Your bed does. Go there.", "Going to bed"),
            Line("LEFT ON SEEN.", "{app} has left you on seen. Take the hint.", "Hint taken"),
            Line("THIS ISN'T RESEARCH.", "Checking the same profile again doesn't count as research.", "Not research"),
            Line("NO FILTER FIXES THIS.", "{count} tries today. There's no filter for that number.", "No filter"),
            Line("POST THIS. I DARE YOU.", "Screenshot this page and post it. Show everyone what {count} tries looks like.", "Screenshot it"),
        ],
    ]

    /// YouTube.
    private static let youtube: [Stage: [Line]] = [
        .first: [
            Line("AUTOPLAY IS OVER.", "You came for one video. That was three hours and a documentary about bridges ago.", "No more bridges"),
            Line("SKIP AD? SKIP APP.", "You can skip this app the same way you skip ads. Fast.", "Skipping it"),
            Line("LIKE AND UNSUBSCRIBE.", "From {app}. Just for today. Subscribe to going outside instead.", "Subscribed"),
            Line("NO MORE SHORTS.", "They're short. You've watched four hundred. That's not short anymore.", "Fair point"),
            Line("WATCH LATER. MUCH LATER.", "Add the rest of today to Watch Later. Then actually go live it.", "Watching later"),
        ],
        .back: [
            Line("REWIND? DENIED.", "You can't rewind today. You can only stop wasting the rest of it.", "Stop wasting"),
            Line("THE COMMENTS CAN WAIT.", "Strangers arguing under a cooking video will still be there tomorrow.", "Let them argue"),
            Line("BUFFERING FOREVER.", "{app} is stuck loading. It'll load again tomorrow. Probably.", "See you then"),
            Line("NOT A TUTORIAL.", "There's no tutorial for getting past this. You'd have found it by now.", "Fair enough"),
            Line("RECOMMENDED: SLEEP.", "Based on your watch history, we recommend a nap. And a glass of water.", "Recommended"),
        ],
        .deep: [
            Line("TRY {count}. STILL NO.", "You've opened {app} more times today than you've opened a window.", "Opening a window"),
            Line("YOU'VE SEEN ENOUGH.", "{count} tries. Enough videos, enough Shorts, enough of this page.", "Enough"),
            Line("SMASH THAT CLOSE BUTTON.", "Like, subscribe, and smash this button. It's the only one that works today.", "Smashing it"),
            Line("THE ALGORITHM IS TIRED.", "Even it doesn't know what to recommend you anymore. Try a walk.", "Trying a walk"),
            Line("END SCREEN.", "This is the end screen. There's no next video. The credits rolled hours ago.", "Roll credits"),
        ],
    ]

    /// Snapchat.
    private static let snapchat: [Stage: [Line]] = [
        .first: [
            Line("YOUR STREAK WILL LIVE.", "Probably. And if it doesn't, it was never a real friendship.", "Risking it"),
            Line("SNAP BACK TO REALITY.", "Reality is the place with no filters and real faces. Try it.", "Snapping back"),
            Line("THE MAP CAN WAIT.", "Everyone's exactly where they were five minutes ago. You checked.", "Stop checking"),
            Line("DISAPPEARING ACT.", "Your messages disappear. So can you. Right now. From {app}.", "Disappearing"),
            Line("NO NEW SNAPS.", "Okay, maybe some. They'll still be there tomorrow, unlike your free time.", "Fair"),
        ],
        .back: [
            Line("STREAK ANXIETY? RELAX.", "It's a number next to a fire emoji. Your sleep is a real number.", "Sleeping"),
            Line("OPENED. CLOSED.", "You opened {app}. I closed it. We can do this all day.", "Please don't"),
            Line("SCREENSHOTTED.", "Just kidding. But imagine if I told everyone you tried again.", "Don't tell"),
            Line("THIS SNAP EXPIRED.", "So did your limit. Both of them, gone for today.", "Gone for today"),
            Line("NOBODY SNAPPED BACK.", "Not in the last two minutes, anyway. Put the phone down.", "Phone down"),
        ],
        .deep: [
            Line("{count} TRIES TODAY.", "Your number one best friend on {app} is this page now.", "Unfriend this page"),
            Line("STREAK: {count} TRIES.", "Wrong streak, champ. This is the one you should end.", "Ending it"),
            Line("GHOST MODE: ON.", "Go ghost. Not on {app}. In real life, away from the phone.", "Going ghost"),
            Line("CHAT IS DEAD. LEAVE.", "Every chat is quiet. The only one still trying is you.", "Leaving"),
            Line("SNAP OUT OF IT.", "{count} tries. Snap out of it. That's the only snap left today.", "Snapping out"),
        ],
    ]

    /// X.
    private static let x: [Stage: [Line]] = [
        .first: [
            Line("THE TIMELINE IS ON FIRE.", "It always is. It doesn't need you to put it out.", "Let it burn"),
            Line("NOBODY WON THAT ARGUMENT.", "Not you, not them. Nobody ever wins on {app}. Log off.", "Logging off"),
            Line("TRENDING: GOING OUTSIDE.", "It's the only trend nobody's posting about. Be early.", "Be early"),
            Line("YOUR TAKE CAN WAIT.", "The world survived without your hot take for centuries. It'll manage one night.", "It'll manage"),
            Line("DON'T READ THE REPLIES.", "You know what's in there. Nothing good has ever come from the replies.", "Not reading"),
        ],
        .back: [
            Line("STILL ARGUING?", "The stranger you're arguing with logged off an hour ago. Join them.", "Joining them"),
            Line("RATIO'D BY A FILTER.", "A block screen just got more engagement than your last post.", "Ouch"),
            Line("NOT YOUR CIRCUS.", "Whatever's happening on {app} right now, it's not your circus.", "Not my monkeys"),
            Line("THE DISCOURSE CAN WAIT.", "It'll be the same discourse tomorrow, with different names.", "It can wait"),
            Line("REFRESH ALL YOU WANT.", "The feed changes. The answer doesn't.", "Stop refreshing"),
        ],
        .deep: [
            Line("ENGAGEMENT FARMING?", "{count} tries today. Even the bots log off eventually.", "Logging off"),
            Line("THIS IS YOUR VILLAIN ARC.", "{count} tries at a locked app is how every villain arc starts.", "No villain arc"),
            Line("TOUCH GRASS, NOT POSTS.", "The grass has no replies, no ratio and no bots.", "Touching grass"),
            Line("PLEASE LOG OFF.", "{count} tries. The timeline will burn without you. It always does.", "Letting it burn"),
            Line("COMMUNITY NOTE:", "This person has tried {count} times today. Readers added context.", "Context added"),
        ],
    ]

    /// Reddit.
    private static let reddit: [Stage: [Line]] = [
        .first: [
            Line("THE THREAD WILL LIVE.", "You don't need 400 more comments from strangers named after snacks.", "Fair"),
            Line("TL;DR: GO OUTSIDE.", "Too long, didn't read: {app} is closed. Go outside.", "Going outside"),
            Line("NO MORE RABBIT HOLES.", "You started on a recipe and ended up reading about shipwrecks. Enough.", "Enough holes"),
            Line("UPVOTE FOR SLEEP.", "This page has one upvote: from your future self. Go to bed.", "Upvoted"),
            Line("EDIT: STILL CLOSED.", "Edit: thanks for the gold, kind stranger. {app} is still closed.", "Kind stranger"),
        ],
        .back: [
            Line("DOWNVOTED.", "Your attempt to open {app} has been downvoted to oblivion.", "Oblivion"),
            Line("THIS IS A REPOST.", "You've tried this already today. Mods, remove this.", "Removed"),
            Line("AM I WRONG FOR THIS?", "For blocking you again? No. You asked me to. Verdict: not wrong.", "Not wrong"),
            Line("SEARCHED IT. NOTHING.", "No subreddit will help you get past this page. Believe me.", "Believing you"),
            Line("LOCKED THREAD.", "This app has been locked by the mods. The mods are me.", "Respect the mods"),
        ],
        .deep: [
            Line("{count} TRIES. KARMA: ZERO.", "You don't get karma for this. Not even the internet kind.", "No karma", short: "KARMA: ZERO."),
            Line("THIS IS A RABBIT HOLE.", "You're {count} tries deep and the bottom is this page.", "Climbing out"),
            Line("BANNED UNTIL MIDNIGHT.", "You've been temporarily banned from {app}. Reason: {count} tries.", "Accept the ban"),
            Line("ASK ME ANYTHING.", "Q: Can I open {app}? A: No. Q: What about now? A: Still no.", "Thanks, OP"),
            Line("UPDATE: STILL NO.", "Update for everyone following: it's {count} tries now. Still no.", "Update noted"),
        ],
    ]

    /// Facebook.
    private static let facebook: [Stage: [Line]] = [
        .first: [
            Line("NOT THE COMMENTS AGAIN.", "Your aunt is arguing with a stranger about soup. You don't need to watch.", "Leave the aunt"),
            Line("MARKETPLACE IS CLOSED.", "That couch will still be pending tomorrow. They always are.", "Still pending"),
            Line("NO NEW MEMORIES TODAY.", "Make some in real life. {app} can remind you in a year.", "Making memories"),
            Line("YOU'RE NOT MISSING OUT.", "It's a birthday you forgot and a recipe you'll never cook.", "Not missing out"),
            Line("POKE? NO.", "Nobody's poked anyone since 2012. Put the phone down.", "Phone down"),
        ],
        .back: [
            Line("IT'S COMPLICATED.", "Your relationship status with {app} today: it's complicated. Mostly closed.", "It's complicated"),
            Line("THE GROUP CAN WAIT.", "The neighborhood group will still be arguing about parking tomorrow.", "Parking can wait"),
            Line("YOU'VE BEEN UNFRIENDED.", "By {app}. Just for today. Don't take it personally.", "Not personal"),
            Line("SEE MORE? SEE LESS.", "You tapped See more on every post today. Now see less.", "Seeing less"),
            Line("UNCLE'S POST CAN WAIT.", "Whatever he shared, it was a scam, a fake quote or both.", "Probably both"),
        ],
        .deep: [
            Line("EVEN GRANDMA LOGGED OFF.", "{count} tries today. Grandma logged off hours ago. Be like grandma.", "Be like grandma"),
            Line("STATUS: STILL BLOCKED.", "Feeling: determined. Location: the same locked app. Again.", "Update status"),
            Line("THIS ISN'T 2009.", "Nobody's farming on here anymore. Go plant something real.", "Planting"),
            Line("THE FEED HAS NO END.", "It goes forever. Your evening doesn't. {count} tries is plenty.", "Plenty"),
            Line("MEMORY UNLOCKED.", "A year from now, {app} will remind you of this. Make it a better memory.", "Better memory"),
        ],
    ]

    /// Netflix, Disney+, Prime Video, Max and Hulu.
    private static let streaming: [Stage: [Line]] = [
        .first: [
            Line("ARE YOU STILL WATCHING?", "Yes, we noticed. That's the problem.", "Caught"),
            Line("NEXT EPISODE: TOMORROW.", "The cliffhanger will survive the night. So will you.", "I'll survive"),
            Line("THE SEASON CAN WAIT.", "You don't need to finish it tonight. It's not going anywhere.", "It can wait"),
            Line("JUST ONE EPISODE? NO.", "It's never just one episode. We've seen your history.", "Busted"),
            Line("SPOILER: YOU'RE DONE.", "The plot twist is that {app} is closed until tomorrow.", "Plot twist"),
        ],
        .back: [
            Line("SKIP INTRO? SKIP APP.", "You skip intros to save time. Save some more. Close it.", "Saving time"),
            Line("BINGE DENIED.", "You've watched enough for one day. The characters need rest too.", "They need rest"),
            Line("THIS ISN'T A CLIFFHANGER.", "It's a block screen. The ending is you going to bed.", "Going to bed"),
            Line("STILL SCROLLING THE MENU?", "You spent 20 minutes choosing and watched nothing. Now do it for free.", "Watching nothing"),
            Line("THE COUCH WANTS A BREAK.", "It's been holding you up all day. Give it the night off.", "Couch's night off"),
        ],
        .deep: [
            Line("{count} TRIES. SEASON FINALE.", "This is the finale. There is no next season. Go to sleep.", "Sleeping", short: "SEASON FINALE."),
            Line("YOU'RE THE SHOW NOW.", "Someone trying {count} times to get back in. It's a reality show. It's bad.", "Cancel it"),
            Line("WATCH YOUR LIFE INSTEAD.", "It's live, it's not scripted, and you're the lead.", "Starring me"),
            Line("TOO MANY EPISODES.", "{count} tries to get back in. Even the show is worried about you.", "Fine, I'm done"),
            Line("STREAMING: UNAVAILABLE.", "In your region. Your region is this couch, until tomorrow.", "Region locked"),
        ],
    ]

    /// Games.
    private static let games: [Stage: [Line]] = [
        .first: [
            Line("GAME OVER.", "No extra lives. No continues. Your thumb is benched for today.", "Benched"),
            Line("NO MORE LIVES.", "You're out of lives. These ones refill at midnight.", "Out of lives"),
            Line("LEVEL COMPLETE: LIMIT.", "You beat today's limit. Reward: nothing. Go outside.", "Claim nothing"),
            Line("PAUSED. FOR TODAY.", "{app} is paused till tomorrow. Real life doesn't have a pause button.", "Unpausing life"),
            Line("ONE MORE LEVEL? NO.", "It's always one more level. Then it's 2am.", "No more levels"),
        ],
        .back: [
            Line("RESPAWN DENIED.", "You can't respawn here. Not today.", "Accept defeat"),
            Line("RAGE QUIT? GOOD.", "Quit {app} for today. That's the only move that wins.", "Winning move"),
            Line("THIS BOSS IS UNBEATABLE.", "The boss is me. I have infinite health and no weak spots.", "I give up"),
            Line("NO CHEAT CODES.", "There's no code that gets you past this page. Believe me.", "No cheats then"),
            Line("YOUR ENERGY IS EMPTY.", "Not in the game. In real life. Recharge with sleep, not gems.", "Recharging"),
        ],
        .deep: [
            Line("{count} TRIES. HIGH SCORE.", "A high score in trying to open a game you can't open. Legendary. Sad.", "Legendary", short: "NEW HIGH SCORE."),
            Line("HARD MODE: YOUR LIFE.", "Real life is the hardest game there is. Go play that for a bit.", "Playing life"),
            Line("SPEEDRUN FAILED.", "Speedrun of getting back into a locked game: {count} tries, zero wins.", "Zero wins"),
            Line("SAVE AND QUIT.", "Your progress is saved. Your day isn't, unless you quit now.", "Saving my day"),
            Line("THE GAME WON.", "It played you {count} times today. Time to log out and level up.", "Leveling up"),
        ],
    ]

    /// Dating apps.
    private static let dating: [Stage: [Line]] = [
        .first: [
            Line("STOP SWIPING.", "Your soulmate isn't on card 400. Go outside, they might be there.", "Going outside"),
            Line("NO NEW MATCHES.", "Okay, there might be. They'll still be there tomorrow.", "Tomorrow then"),
            Line("SWIPE LEFT ON THIS.", "On {app}, for today. You've swiped enough to power a small city.", "Swiped left"),
            Line("THEY'LL TEXT BACK.", "Or they won't. Either way, staring at {app} doesn't change it.", "Stop staring"),
            Line("IT'S A MATCH: NO.", "You and {app} are not a match tonight. It's not you. It's the limit.", "It's the limit"),
        ],
        .back: [
            Line("PLAYING HARD TO GET.", "Be the one who's hard to reach tonight. It's attractive.", "Hard to get"),
            Line("UNMATCHED.", "{app} has unmatched you for the day. It happens to the best of us.", "It happens"),
            Line("BIO SAYS ADVENTUROUS.", "Prove it. Go somewhere that isn't {app}.", "Proving it"),
            Line("THE NEXT ONE ISN'T IT.", "Neither is the one after that. Put the phone down.", "Phone down"),
            Line("LOVE CAN WAIT.", "Till tomorrow, at least. Love is patient. Be like love.", "Being patient"),
        ],
        .deep: [
            Line("{count} TRIES. ROMANTIC.", "Not really. But it is committed. Shame it's to an app.", "Committed"),
            Line("RED FLAG: YOU.", "Trying {count} times in one day is a red flag. Sorry.", "Red flag noted"),
            Line("YOU'RE GIVING DESPERATE.", "{count} tries. Nobody's ever been charmed by this. Close it.", "Not desperate"),
            Line("THE SPARK IS GONE.", "Between you and {app}, at least for today. Time to move on.", "Moving on"),
            Line("TRY MEETING PEOPLE.", "In person. With faces. It's how your parents did it.", "Old school"),
        ],
    ]

    /// Shopping apps.
    private static let shopping: [Stage: [Line]] = [
        .first: [
            Line("PUT THE CART DOWN.", "You don't need it. Your bank account agrees.", "Cart down"),
            Line("YOU DON'T NEED IT.", "Whatever it is, you lived without it until five minutes ago.", "Lived without it"),
            Line("CHECKOUT IS CLOSED.", "Your wallet asked for a day off. I said yes.", "Day off, wallet"),
            Line("ADDED TO CART: NOTHING.", "That's the best deal you'll get all day.", "Best deal"),
            Line("FREE SHIPPING ISN'T FREE.", "It costs your time, your money and your hallway space.", "Fair point"),
        ],
        .back: [
            Line("THE SALE ISN'T ENDING.", "It says it ends today. It said that yesterday too.", "Classic"),
            Line("STOP BROWSING.", "Looking without buying still costs you an evening.", "Done browsing"),
            Line("NO MORE GADGETS.", "The last one is still in the box. Use that first.", "Opening the box"),
            Line("WISHLIST, NOT CART.", "Put it on the wishlist and wait a week. You won't want it.", "Wishlisting it"),
            Line("DELIVERY: NEVER.", "Nothing new is arriving today because nothing new is being bought.", "Fair"),
        ],
        .deep: [
            Line("{count} TRIES. FOR STUFF.", "You've tried harder to shop today than to save. Interesting.", "Saving instead"),
            Line("YOUR BANK SAYS THANKS.", "It doesn't usually get a day off. Let it enjoy this.", "You're welcome"),
            Line("ADD TO CART: SLEEP.", "It's free, there's no shipping and you'll love it.", "Adding sleep"),
            Line("RETAIL THERAPY: NO.", "Try actual therapy, or a walk. Both have better returns.", "Better returns"),
            Line("BUYER'S REMORSE: SKIPPED.", "You're welcome. This page just saved you money. Again.", "Thank you"),
        ],
    ]
}
