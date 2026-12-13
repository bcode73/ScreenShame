import Foundation

/// Usage severity buckets that drive roast intensity.
enum UsageTier: Int, CaseIterable, Comparable {
    case light     // < 2h
    case moderate  // 2–4h
    case heavy     // 4–6h
    case doomed    // 6h+

    init(minutes: Int) {
        switch minutes {
        case ..<120: self = .light
        case 120..<240: self = .moderate
        case 240..<360: self = .heavy
        default: self = .doomed
        }
    }

    var label: String {
        switch self {
        case .light: "MILDLY ONLINE"
        case .moderate: "CHRONICALLY ONLINE"
        case .heavy: "TERMINALLY ONLINE"
        case .doomed: "BEYOND SAVING"
        }
    }

    /// 0...1 severity, used for meters.
    var severity: Double { Double(rawValue + 1) / Double(UsageTier.allCases.count) }

    static func < (lhs: UsageTier, rhs: UsageTier) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Deterministic roast generator. The same inputs on the same day return the same roast,
/// so the app, widgets and shield stay in sync without any coordination.
/// `{time}` placeholders are replaced with the formatted duration.
enum RoastEngine {

    // MARK: - Public API

    /// Full-length roast for the dashboard, share card and widgets.
    static func roast(minutes: Int, persona: Persona, date: Date = .now, variant: Int = 0) -> String {
        let tier = UsageTier(minutes: minutes)
        let pool = roasts(for: persona, tier: tier)
        let line = pick(from: pool, minutes: minutes, date: date, variant: variant)
        return line.replacingOccurrences(of: "{time}", with: ShameTime.format(minutes))
    }

    /// 1–3 word uppercase verdict, e.g. "GO OUTSIDE", for Lock Screen widgets.
    static func shortRoast(minutes: Int, persona: Persona, date: Date = .now) -> String {
        let pool = shortRoasts(for: persona, tier: UsageTier(minutes: minutes))
        return pick(from: pool, minutes: minutes, date: date, variant: 0)
    }

    /// Headline for the system Shield screen.
    static func shieldTitle(persona: Persona, date: Date = .now, salt: Int = 0) -> String {
        pick(from: shieldTitles(for: persona), minutes: 0, date: date, variant: salt)
    }

    /// Subtitle for the system Shield screen.
    static func shieldSubtitle(persona: Persona, limitMinutes: Int, appName: String?) -> String {
        let limit = ShameTime.formatLimit(limitMinutes)
        let target = appName.map { "on \($0)" } ?? "here"
        switch persona {
        case .drillSergeant:
            return "You burned your \(limit) ration \(target). Mission over. Get off the glass and move, recruit."
        case .disappointedMom:
            return "You already spent your \(limit) \(target), sweetie. Go drink some water and call your mother."
        case .toxicEx:
            return "You agreed to \(limit) \(target). You always break your promises. Not this time."
        case .genZ:
            return "Your \(limit) \(target) is gone, bestie. The grass is literally right there. Go."
        }
    }

    /// Text for the opt-in 9pm notification. It can't know today's number (Apple keeps that
    /// inside the report), so it calls the user back to the app to see it.
    static func nightlyNudge(persona: Persona, date: Date = .now) -> String {
        pick(from: nightlyNudges(for: persona), minutes: 0, date: date, variant: 0)
    }

    /// Body of the notification sent when the blocker's shield goes up.
    static func limitHitNotice(persona: Persona, limitMinutes: Int) -> String {
        let limit = ShameTime.formatLimit(limitMinutes)
        switch persona {
        case .drillSergeant: return "\(limit) used up. Your apps are locked until midnight. Move out, recruit."
        case .disappointedMom: return "That's your \(limit) for today, sweetie. Those apps are closed until tomorrow."
        case .toxicEx: return "\(limit), just like you promised. Funny how you need an app to keep your word."
        case .genZ: return "\(limit) and it's over for today. The apps are locked, the grass is open."
        }
    }

    /// All full roasts for a persona and tier (for previews and tests).
    static func roasts(for persona: Persona, tier: UsageTier) -> [String] {
        library[persona]?[tier] ?? ["{time}. Put the phone down."]
    }

    /// Total number of full roasts in the library.
    static var totalRoastCount: Int {
        library.values.reduce(0) { $0 + $1.values.reduce(0) { $0 + $1.count } }
    }

    // MARK: - Selection

    private static func pick(from pool: [String], minutes: Int, date: Date, variant: Int) -> String {
        guard !pool.isEmpty else { return "" }
        let day = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        // Changes every 30 minutes of usage and every day, but stays stable in between.
        let seed = day &* 31 &+ (minutes / 30) &* 7 &+ variant
        let index = ((seed % pool.count) + pool.count) % pool.count
        return pool[index]
    }

    // MARK: - Library (64 full roasts: 4 personas × 4 tiers × 4)

    private static let library: [Persona: [UsageTier: [String]]] = [
        .drillSergeant: [
            .light: [
                "{time}? Acceptable, recruit. Don't let it go to your head. That's still {time} you'll never get back.",
                "{time} on the screen. Barely passing. I've seen privates with more discipline in a mess hall.",
                "Only {time}. Fine. Now put it in your pocket before I change my mind.",
                "{time}. You survived today. Tomorrow I want it lower, maggot.",
            ],
            .moderate: [
                "{time}? That's a full patrol shift spent poking glass. Drop and give me 20.",
                "{time} of scrolling. Your thumb is the only muscle you trained today, soldier.",
                "I said eyes FRONT, not eyes on the feed. {time}. Unacceptable.",
                "{time}! You call that discipline? I call it desertion from your own life.",
            ],
            .heavy: [
                "{time} on that phone. The enemy didn't even have to fire a shot. You surrendered.",
                "{time}. That's a full workday AWOL from reality. Latrine duty. Now.",
                "Recruit, {time} of screen time goes on your permanent record.",
                "{time}?! My grandmother scrolls less, and she's been dead for eleven years.",
            ],
            .doomed: [
                "{time}? Drop and give me 50, you pathetic thumb-scroller.",
                "{time}. I have never in my career seen a thumb this out of shape from overuse.",
                "{time} staring at a rectangle. You are a disgrace to the uniform and to daylight.",
                "{time}?! Hit the deck! You've sat still so long you're basically a screensaver.",
            ],
        ],
        .disappointedMom: [
            .light: [
                "{time} today. I'm proud of you, sweetie. Now call your grandmother.",
                "Only {time}? See, I knew you had it in you. Was that so hard?",
                "{time}. Good. Maybe now you'll have time to clean your room.",
                "{time}. Not bad, honey. Still, I didn't carry you for nine months so you could stare at that thing.",
            ],
            .moderate: [
                "{time}. I noticed. I always notice.",
                "{time} on the phone, but you couldn't text me back? Okay. That's fine. It's fine.",
                "Sweetie, {time}. Your cousin got promoted today. Just saying.",
                "{time}? I made dinner, you know. It's cold now.",
            ],
            .heavy: [
                "I'm not mad, just disappointed you spent {time} staring at pixels.",
                "{time}. I didn't raise you to be a phone charger with legs.",
                "{time} today. Go outside and remind the sun what your face looks like.",
                "{time}? And I told the neighbors you were doing so well.",
            ],
            .doomed: [
                "{time}. I'm not crying. You're crying. Okay, I'm crying.",
                "{time}?! Where did I go wrong? Was it the iPad at age six? It was the iPad.",
                "{time}. I'll just sit here in the dark. Don't worry about me.",
                "{time} on that phone. I'm changing the Wi-Fi password and I'm not telling you.",
            ],
        ],
        .toxicEx: [
            .light: [
                "{time}? Wow, look at you pretending you have a life now.",
                "Only {time}. Who are you trying to impress? Me? Ugh. It's working.",
                "{time}. Cute. You still watched my story though, didn't you?",
                "{time}. Growth looks weird on you. I don't like it.",
            ],
            .moderate: [
                "{time} on your phone and not one text back. Interesting.",
                "Oh, so you have {time} for Reels but not for closure. Got it.",
                "{time}. You always did love your phone more than me.",
                "{time}? Typing... stopped typing... classic you.",
            ],
            .heavy: [
                "Ignoring my texts just to spend {time} on TikTok? Classic.",
                "{time}. And you said I was the one who needed attention.",
                "{time} of screen time. Your new situationship is a For You Page.",
                "{time}? This is exactly why we didn't work out.",
            ],
            .doomed: [
                "{time}. Even I was never this obsessed with you, and I was a LOT.",
                "{time}? You're in a toxic relationship with a glass rectangle.",
                "{time} wasted. I'd say I'm surprised, but I dated you.",
                "{time}. Block me if you want. Your screen time is still the bigger red flag.",
            ],
        ],
        .genZ: [
            .light: [
                "{time}? Touching grass era. Slay, honestly.",
                "{time} is lowkey respectable. Main character behavior.",
                "Only {time}. Who are you and what did you do with the doomscroller?",
                "{time}. Not you having a life. We love to see it.",
            ],
            .moderate: [
                "{time} is giving... mid. Not the flex you think it is.",
                "{time}? It's giving terminally online starter pack.",
                "{time} of scrolling and the algorithm still doesn't respect you.",
                "Bestie, {time}. The grass misses you. Real.",
            ],
            .heavy: [
                "{time}. Brainrot speedrun, any%, new world record.",
                "{time}?? Your attention span is in the backrooms.",
                "{time}. No cap, your phone has more of a life than you do.",
                "{time}. Bestie, this is a cry for help fr.",
            ],
            .doomed: [
                "{time} of screen time is crazy work. Touch grass immediately.",
                "{time}. Your brain is officially cooked. Like, well done.",
                "{time}?? Respectfully, log off and go find a tree.",
                "{time}. This is your villain origin story and the villain is your thumb.",
            ],
        ],
    ]

    private static func shortRoasts(for persona: Persona, tier: UsageTier) -> [String] {
        switch (persona, tier) {
        case (.drillSergeant, .light): ["AT EASE, RECRUIT", "BARELY PASSING"]
        case (.drillSergeant, .moderate): ["DROP AND GIVE 20", "EYES OFF THE FEED"]
        case (.drillSergeant, .heavy): ["YOU'RE AWOL", "LATRINE DUTY"]
        case (.drillSergeant, .doomed): ["DROP AND GIVE 50", "HIT THE DECK"]
        case (.disappointedMom, .light): ["CALL GRANDMA", "PROUD OF YOU, HON"]
        case (.disappointedMom, .moderate): ["DINNER'S COLD", "I'M NOT MAD"]
        case (.disappointedMom, .heavy): ["SO DISAPPOINTED", "GO OUTSIDE"]
        case (.disappointedMom, .doomed): ["WI-FI IS CHANGED", "WHERE DID I FAIL"]
        case (.toxicEx, .light): ["WHO'S THIS FOR?", "STILL STALKING ME?"]
        case (.toxicEx, .moderate): ["TEXT BACK THO", "TYPING... STOPPED"]
        case (.toxicEx, .heavy): ["CLASSIC YOU", "RED FLAG"]
        case (.toxicEx, .doomed): ["SEEK HELP", "BLOCKED & REPORTED"]
        case (.genZ, .light): ["SLAY. STAY OFF", "MAIN CHARACTER"]
        case (.genZ, .moderate): ["GIVING MID", "TERMINALLY ONLINE"]
        case (.genZ, .heavy): ["CRAZY WORK", "GO OUTSIDE"]
        case (.genZ, .doomed): ["FULLY COOKED", "TOUCH GRASS NOW"]
        }
    }

    private static func nightlyNudges(for persona: Persona) -> [String] {
        switch persona {
        case .drillSergeant: [
            "Inspection time, recruit. Open up and see what your thumbs did today.",
            "Your screen time report is in. It's ugly, soldier.",
            "Daily debrief. Report to the app and face your numbers.",
            "Another day on the glass? Get in here and see the damage.",
            "Lights out soon. First you look at what you did today.",
        ]
        case .disappointedMom: [
            "I saw your screen time today. Come here, we need to talk.",
            "Did you eat today, or just scroll? Open up, sweetie.",
            "Sit down, sweetie. Let's look at your numbers together.",
            "Your aunties keep asking how long you were on your phone. What do I tell them?",
            "Bedtime soon. Come see what you did with your day first.",
        ]
        case .toxicEx: [
            "Guess who spent all day on their phone again. I kept receipts.",
            "You had time to scroll all day but no time to text back. Come see.",
            "Your screen time called. It says you're still the problem.",
            "Don't act surprised. Open the app and look at what you did.",
            "Told you so. Open the app and see for yourself.",
        ]
        case .genZ: [
            "Your screen time is cooked. Open the app and face it.",
            "Daily brainrot report just dropped. It's giving unemployed.",
            "Be so for real right now. Come see your screen time.",
            "No thoughts, just scrolling. Open up and see the damage, bestie.",
            "The grass waited all day. Come see how long you ignored it.",
        ]
        }
    }

    private static func shieldTitles(for persona: Persona) -> [String] {
        switch persona {
        case .drillSergeant: ["HALT, RECRUIT.", "STAND DOWN, SOLDIER.", "THIS APP IS OFF-LIMITS."]
        case .disappointedMom: ["Sweetie. No.", "We talked about this.", "Put it down. Now."]
        case .toxicEx: ["Back again? Pathetic.", "You said you'd changed.", "We're done here."]
        case .genZ: ["Bestie, you're cooked.", "It's giving relapse.", "Not you trying again."]
        }
    }
}
