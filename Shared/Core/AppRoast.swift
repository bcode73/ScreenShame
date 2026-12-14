import Foundation

/// What the Screen Time report knows about the day. Only the report extension sees real app
/// names, so these roasts show up in the dashboard report and the onboarding reveal.
/// Widgets and Shame Cards only know the total and keep using `RoastEngine`.
struct UsageFacts {
    var totalMinutes: Int
    var topAppName: String?
    var topAppBundleID: String? = nil
    var topAppMinutes: Int = 0
    /// The top app sits in Screen Time's Games category.
    var topAppIsGame: Bool = false
    var pickups: Int = 0
    var firstPickup: Date? = nil
    var longestMinutes: Int = 0
    /// The numbers are a daily average of earlier days (onboarding reveal), not today.
    var isDailyAverage: Bool = false
}

/// Roasts that name the app that ate the day, plus a few built on pickups and sessions.
/// The style picked in the app still voices widgets, the block screen and notifications.
///
/// Placeholders: `{app}` app name, `{appTime}` time in it, `{pickups}`, `{every}` minutes
/// between pickups, `{first}` first pickup time, `{longest}` longest single session.
enum AppRoast {

    /// The report's headline roast. Falls back to the style's roast when no app stands out.
    static func headline(_ facts: UsageFacts, persona: Persona, date: Date = .now, variant: Int = 0) -> String {
        // A missing name comes back as the bundle ID or "Unknown app": never roast with those.
        guard let name = facts.topAppName?.trimmingCharacters(in: .whitespaces), !name.isEmpty,
              name != "Unknown app", !(name.contains(".") && !name.contains(" ")),
              facts.topAppMinutes >= 10 else {
            return RoastEngine.roast(minutes: facts.totalMinutes, persona: persona, date: date, variant: variant)
        }
        let kind = Kind(bundleID: facts.topAppBundleID, name: name, isGame: facts.topAppIsGame)
        let appLines = kind.map { lines[$0] ?? generic } ?? generic
        let extra = dataLines(facts, date: date)

        let day = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        let seed = abs(day &* 31 &+ (facts.totalMinutes / 30) &* 7 &+ variant)
        // Mostly about the app; every third pick uses pickups or sessions when they're bad enough.
        let pool = (!extra.isEmpty && seed % 3 == 2) ? extra : appLines
        let line = pool[seed % pool.count]
        return fill(line, facts: facts, appName: name, date: date)
    }

    // MARK: - Apps

    enum Kind: CaseIterable {
        case tiktok, instagram, youtube, x, snapchat, reddit, streaming, messaging, facebook,
             threads, pinterest, discord, twitch, dating, games, browser, linkedin, shopping

        init?(bundleID: String?, name: String, isGame: Bool) {
            let id = (bundleID ?? "").lowercased()
            let name = name.lowercased()
            if let match = Kind.allCases.first(where: { kind in
                kind.bundlePrefixes.contains { !id.isEmpty && id.hasPrefix($0) } || kind.names.contains(name)
            }) {
                self = match
            } else if isGame {
                self = .games
            } else {
                return nil
            }
        }

        var bundlePrefixes: [String] {
            switch self {
            case .tiktok: ["com.zhiliaoapp.musically", "com.ss.iphone.ugc"]
            case .instagram: ["com.burbn.instagram"]
            case .youtube: ["com.google.ios.youtube"]
            case .x: ["com.atebits.tweetie2"]
            case .snapchat: ["com.toyopagroup.picaboo"]
            case .reddit: ["com.reddit."]
            case .streaming: ["com.netflix.", "com.disney.disneyplus", "com.amazon.aiv.", "com.wbd.stream", "com.hbo.", "com.hulu."]
            case .messaging: ["net.whatsapp.", "com.apple.mobilesms", "ph.telegra.", "com.facebook.messenger", "org.whispersystems.signal"]
            case .facebook: ["com.facebook.facebook"]
            case .threads: ["com.burbn.barcelona"]
            case .pinterest: ["pinterest"]
            case .discord: ["com.hammerandchisel.discord"]
            case .twitch: ["tv.twitch"]
            case .dating: ["com.cardify.tinder", "co.hinge.", "com.moxco.bumble", "com.bumble."]
            case .games: ["com.midasplayer.", "com.king.", "com.roblox.", "com.supercell.", "com.mojang."]
            case .browser: ["com.apple.mobilesafari", "com.google.chrome.ios", "org.mozilla.ios.", "com.brave.ios."]
            case .linkedin: ["com.linkedin."]
            case .shopping: ["com.amazon.amazon", "com.einnovation.temu", "zzkko.com.", "com.ebay."]
            }
        }

        var names: [String] {
            switch self {
            case .tiktok: ["tiktok"]
            case .instagram: ["instagram"]
            case .youtube: ["youtube"]
            case .x: ["x", "twitter"]
            case .snapchat: ["snapchat"]
            case .reddit: ["reddit"]
            case .streaming: ["netflix", "disney+", "prime video", "max", "hbo max", "hulu"]
            case .messaging: ["whatsapp", "messages", "telegram", "messenger", "signal"]
            case .facebook: ["facebook"]
            case .threads: ["threads"]
            case .pinterest: ["pinterest"]
            case .discord: ["discord"]
            case .twitch: ["twitch"]
            case .dating: ["tinder", "hinge", "bumble"]
            case .games: ["candy crush saga", "roblox", "clash royale", "clash of clans", "minecraft", "royal match"]
            case .browser: ["safari", "chrome", "firefox", "brave"]
            case .linkedin: ["linkedin"]
            case .shopping: ["amazon", "temu", "shein", "ebay"]
            }
        }
    }

    static let generic = [
        "{appTime} on {app}. Whatever that app is, it owns you.",
        "{appTime} on {app}. Name one thing you got out of it. Exactly.",
        "{appTime} on {app}. That app got more of you than anyone you love.",
        "{appTime} on {app}. The app won. You lost. Same as yesterday.",
        "{appTime} on {app}. You'll forget all of it by tomorrow. The app won't forget you.",
    ]

    static let lines: [Kind: [String]] = [
        .tiktok: [
            "{appTime} on TikTok and you still can't dance. Or cook. Or do anything, really.",
            "You gave TikTok {appTime}. It forgot you the second you swiped.",
            "{appTime} on TikTok. Strangers got rich off your attention. You got nothing.",
            "{appTime} on TikTok. You saved 40 life hacks and your life still needs hacking.",
            "{appTime} of TikTok. Your attention span is now shorter than the videos.",
            "{appTime} on TikTok watching people chase their goals. Yours is the next video.",
        ],
        .instagram: [
            "{appTime} on Instagram watching people live better than you. They are. Every day.",
            "{appTime} on Instagram. Your ex posted once. You've seen it 11 times. Pathetic.",
            "{appTime} on Instagram and still no post. Everyone's living. You're the audience.",
            "{appTime} on Instagram double-tapping strangers. Your own family can't get a reply.",
            "{appTime} of other people's stories on Instagram. Yours hasn't started.",
            "{appTime} on Instagram comparing your life to highlight reels. You lost.",
        ],
        .youtube: [
            "{appTime} on YouTube. You came for a 5-minute tutorial. Nothing got fixed. Including you.",
            "{appTime} watching people on YouTube do everything you keep saying you'll do.",
            "{appTime} on YouTube. You know the full history of a shipwreck and none of your own plans.",
            "{appTime} of YouTube. 'Just one more video' was 14 videos ago.",
            "{appTime} on YouTube watching a stranger's day in the life. Get your own.",
            "{appTime} on YouTube. More productivity videos than productive hours. Again.",
        ],
        .x: [
            "{appTime} on X arguing with strangers. You lost. Every single time.",
            "{appTime} on X. Nobody asked what you think. You told them anyway.",
            "{appTime} on X getting mad at people who've already forgotten you exist.",
            "{appTime} on X. You read 300 hot takes and still don't have a thought of your own.",
            "{appTime} on X. Somewhere a bot is having a better day than you.",
        ],
        .snapchat: [
            "{appTime} on Snapchat keeping streaks with people who'd forget your birthday.",
            "{appTime} on Snapchat. Your streaks have lasted longer than your relationships.",
            "{appTime} on Snapchat sending photos of your ceiling. Riveting stuff.",
            "{appTime} on Snapchat. Your Snap Score is up. Everything else is down.",
            "{appTime} on Snapchat checking who viewed your story. Nobody important did.",
        ],
        .reddit: [
            "{appTime} on Reddit. You know everything about everything and you've done nothing.",
            "{appTime} on Reddit taking life advice from strangers with worse lives.",
            "{appTime} on Reddit reading 'Am I the jerk?' posts. Try a mirror.",
            "{appTime} on Reddit. Your karma is up. Your life isn't.",
            "{appTime} on Reddit, an expert in 40 subjects and a beginner at your own life.",
        ],
        .streaming: [
            "Even {app} paused to ask if you're okay.",
            "{appTime} on {app}. The characters have more going on than you do.",
            "{appTime} on {app}. You finished a whole season and started nothing of your own.",
            "{appTime} of {app}. 'Are you still watching?' Yes. That's the problem.",
            "{appTime} on {app}. The main character went through a lot. You went from couch to couch.",
        ],
        .messaging: [
            "{appTime} on {app}. Still left your mom on read. Impressive, in the worst way.",
            "{appTime} on {app} and you said nothing worth screenshotting.",
            "{appTime} on {app}, typing 'lol' with a completely straight face.",
            "{appTime} on {app}. The group chat would be fine without you. It's been fine.",
            "{appTime} on {app} writing paragraphs to people who reply 'k'.",
        ],
        .facebook: [
            "{appTime} on Facebook. Even your aunt logged off before you did.",
            "{appTime} on Facebook arguing with people from school. They didn't like you then either.",
            "{appTime} on Facebook. You're the youngest person there and you're still losing.",
            "{appTime} on Facebook Marketplace looking at couches. You already live on one.",
            "{appTime} on Facebook. Your feed is 90% birthdays you forgot.",
        ],
        .threads: [
            "{appTime} on Threads. Nobody's reading your takes. Including you.",
            "{appTime} on Threads, posting into the void. The void left you on read.",
            "{appTime} on Threads. You found the one app quieter than your social life.",
            "{appTime} on Threads. Even the people who post there don't stay this long.",
        ],
        .pinterest: [
            "{appTime} on Pinterest planning a life you'll never get off the couch for.",
            "{appTime} on Pinterest. 400 pins. Zero projects. Classic.",
            "{appTime} on Pinterest designing a dream home from your messy bedroom.",
            "{appTime} on Pinterest. Your mood board has more direction than you.",
            "{appTime} on Pinterest saving outfits for places you'll never go.",
        ],
        .discord: [
            "{appTime} on Discord. 14 servers. Zero plans.",
            "{appTime} on Discord, typing in a channel nobody's read since Tuesday.",
            "{appTime} on Discord. Even the bots logged off before you.",
            "{appTime} on Discord. Your best friend is a username you've never seen in person.",
            "{appTime} on Discord. Moderator of a server. Stranger to your own life.",
        ],
        .twitch: [
            "{appTime} on Twitch watching a stranger live their life. They're getting paid. You're not.",
            "{appTime} on Twitch. You donated your whole evening to a millionaire. Generous.",
            "{appTime} on Twitch. More time in that chat than in any room with real people.",
            "{appTime} on Twitch, typing in a chat that moves too fast for anyone to read you.",
            "{appTime} watching someone else play on Twitch. Imagine having your own hobby.",
        ],
        .dating: [
            "{appTime} on {app}, getting rejected by strangers at record speed.",
            "{appTime} on {app}. Your thumb has been on more dates than you have.",
            "{appTime} on {app} judging strangers. They're judging you back. Harder.",
            "{appTime} on {app}. Put the phone down and become someone worth matching with.",
            "{appTime} on {app}. Swiping is your whole personality now, and it's not working.",
        ],
        .games: [
            "{appTime} on {app}. Level 4,000 in a game. Level 1 in life.",
            "{appTime} on {app}. Somewhere a 9-year-old is better at this than you. And at life.",
            "{appTime} on {app}. The game was built to waste your time. It worked.",
            "{appTime} on {app}. Staring at a wall would have left you with more.",
            "{appTime} on {app}. No prize. No trophy. Just time you don't get back.",
        ],
        .browser: [
            "{appTime} in {app}. 47 tabs open. Zero things done.",
            "{appTime} in {app}, googling things you'll forget by dinner.",
            "{appTime} in {app}. Your search history would get you uninvited from things.",
            "{appTime} in {app}, reading the first line of 200 articles.",
            "{appTime} in {app}. You clicked one link at lunch. It's been a journey.",
        ],
        .linkedin: [
            "{appTime} on LinkedIn reading other people's promotions. Congrats to them.",
            "{appTime} on LinkedIn. Everyone's humbled to announce something. You're just humbled.",
            "{appTime} on LinkedIn pretending this counts as working.",
            "{appTime} on LinkedIn. Scrolling, but in a tie.",
        ],
        .shopping: [
            "{appTime} on {app} filling a cart with stuff you'll forget you ordered.",
            "{appTime} on {app}. Retail therapy is still not therapy.",
            "{appTime} on {app}, comparing 30 versions of the same phone case.",
            "{appTime} on {app}. Your cart has more going on than your calendar.",
        ],
    ]

    // MARK: - Pickups and sessions

    static let pickupLines = [
        "{pickups} pickups. Once every {every} minutes. Your phone has you on a leash.",
        "You picked it up {pickups} times. A dog with a ball has more self-control.",
        "{pickups} pickups. You check that phone like it owes you money.",
        "{pickups} pickups. Every {every} minutes, like clockwork. Like a lab rat.",
    ]

    static let firstPickupLines = [
        "First pickup: {first}. The phone got you before your own thoughts did.",
        "First pickup: {first}. You didn't even make it out of bed first.",
        "First pickup: {first}. Your phone said good morning. Nobody else did.",
    ]

    static let longestLines = [
        "Longest session: {longest} without moving. Your houseplant did more.",
        "Longest session: {longest} straight. Most people blink.",
        "Longest session: {longest}. You didn't look up once. Not once.",
    ]

    private static func dataLines(_ facts: UsageFacts, date: Date) -> [String] {
        var pool: [String] = []
        if let every = minutesBetweenPickups(facts, date: date), facts.pickups >= 40, every <= 20 {
            pool += pickupLines
        }
        if !facts.isDailyAverage, let first = facts.firstPickup,
           Calendar.current.component(.hour, from: first) < 9 {
            pool += firstPickupLines
        }
        if facts.longestMinutes >= 45 {
            pool += longestLines
        }
        return pool
    }

    /// Minutes awake divided by pickups. Today: since the first pickup. Average: a 16-hour day.
    private static func minutesBetweenPickups(_ facts: UsageFacts, date: Date) -> Int? {
        guard facts.pickups > 0 else { return nil }
        let awake: Double
        if facts.isDailyAverage {
            awake = 16 * 60
        } else {
            let start = facts.firstPickup ?? Calendar.current.date(bySettingHour: 7, minute: 0, second: 0, of: date) ?? date
            awake = max(60, date.timeIntervalSince(start) / 60)
        }
        return max(1, Int((awake / Double(facts.pickups)).rounded()))
    }

    private static func fill(_ line: String, facts: UsageFacts, appName: String, date: Date) -> String {
        var out = line
            .replacingOccurrences(of: "{app}", with: appName)
            .replacingOccurrences(of: "{appTime}", with: ShameTime.format(facts.topAppMinutes))
            .replacingOccurrences(of: "{pickups}", with: "\(facts.pickups)")
            .replacingOccurrences(of: "{longest}", with: ShameTime.format(facts.longestMinutes))
        if let every = minutesBetweenPickups(facts, date: date) {
            out = out.replacingOccurrences(of: "{every}", with: "\(every)")
        }
        if let first = facts.firstPickup {
            out = out.replacingOccurrences(of: "{first}", with: first.formatted(date: .omitted, time: .shortened))
        }
        return out
    }
}
