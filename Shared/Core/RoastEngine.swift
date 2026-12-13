import Foundation

/// Usage severity buckets that drive roast intensity.
enum UsageTier: Int, CaseIterable, Comparable {
    case light     // under 2h
    case moderate  // 2h to 4h
    case heavy     // 4h to 6h
    case doomed    // 6h and up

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
///
/// Placeholders in roasts: `{time}` today's total, `{year}` days a year at that rate,
/// `{pct}` share of a 16-hour waking day.
/// Placeholders on the shield: `{app}`, `{limit}`, `{year}` (for the limit), `{n}` attempt number.
enum RoastEngine {

    /// Longest roast the Lock Screen rectangular widget shows without cutting it off.
    static let widgetMaxLength = 64

    // MARK: - Roasts

    /// Full-length roast for the dashboard, share card and widgets.
    static func roast(minutes: Int, persona: Persona, date: Date = .now, variant: Int = 0) -> String {
        let pool = roasts(for: persona, tier: UsageTier(minutes: minutes))
        return fill(pick(from: pool, minutes: minutes, date: date, variant: variant), minutes: minutes)
    }

    /// A roast short enough for the Lock Screen widget. Prefers today's roast when it fits.
    static func widgetRoast(minutes: Int, persona: Persona, date: Date = .now) -> String {
        let full = roast(minutes: minutes, persona: persona, date: date)
        if full.count <= widgetMaxLength { return full }
        let fitting = roasts(for: persona, tier: UsageTier(minutes: minutes))
            .map { fill($0, minutes: minutes) }
            .filter { $0.count <= widgetMaxLength }
        if !fitting.isEmpty { return pick(from: fitting, minutes: minutes, date: date, variant: 0) }
        return "\(ShameTime.format(minutes)). \(shortRoast(minutes: minutes, persona: persona, date: date))"
    }

    /// 1 to 3 word uppercase verdict, e.g. "GO OUTSIDE", for Lock Screen widgets.
    static func shortRoast(minutes: Int, persona: Persona, date: Date = .now) -> String {
        let pool = shortRoasts(for: persona, tier: UsageTier(minutes: minutes))
        return pick(from: pool, minutes: minutes, date: date, variant: 0)
    }

    /// All full roasts for a persona and tier, with placeholders (for previews and tests).
    static func roasts(for persona: Persona, tier: UsageTier) -> [String] {
        library[persona]?[tier] ?? ["{time}. Put the phone down."]
    }

    /// Total number of full roasts in the library.
    static var totalRoastCount: Int {
        library.values.reduce(0) { $0 + $1.values.reduce(0) { $0 + $1.count } }
    }

    // MARK: - Shield

    /// Escalation on the block screen. `attempt` is today's attempt number, starting at 1;
    /// the ShieldAction extension counts every "Close App" tap, so the caller passes taps + 1.
    static func shieldTitle(persona: Persona, date: Date = .now, salt: Int = 0, attempt: Int = 1) -> String {
        if attempt >= 6 { return "ATTEMPT #\(attempt). SERIOUSLY?" }
        return pick(from: shieldTitles(for: persona), minutes: 0, date: date, variant: salt &+ attempt)
    }

    static func shieldSubtitle(
        persona: Persona,
        limitMinutes: Int,
        appName: String?,
        attempt: Int = 1,
        date: Date = .now,
        salt: Int = 0
    ) -> String {
        let pool = attempt > 1 ? shieldRepeatLines(for: persona) : shieldLines(for: persona)
        let line = pick(from: pool, minutes: 0, date: date, variant: salt &+ attempt)
        let app = appName.flatMap { $0.isEmpty ? nil : $0 } ?? "this app"
        return line
            .replacingOccurrences(of: "{app}", with: app)
            .replacingOccurrences(of: "{limit}", with: ShameTime.formatLimit(limitMinutes))
            .replacingOccurrences(of: "{year}", with: days(ShameTime.daysPerYear(minutesPerDay: limitMinutes)))
            .replacingOccurrences(of: "{n}", with: "\(attempt)")
    }

    /// The shield's only button. It gets more humiliating the more often it's needed.
    static func shieldButton(attempt: Int) -> String {
        switch attempt {
        case ...1: "Close App & Touch Grass"
        case 2: "Fine. Close It."
        case 3...4: "Close It. Again."
        default: "Close It. I'm Weak."
        }
    }

    // MARK: - Notifications

    /// Text for the opt-in 9pm notification. It can't know today's number (Apple keeps that
    /// inside the report), so it calls the user back to the app to see it.
    static func nightlyNudge(persona: Persona, date: Date = .now) -> String {
        pick(from: nightlyNudges(for: persona), minutes: 0, date: date, variant: 0)
    }

    /// Body of the notification sent when the blocker's shield goes up.
    static func limitHitNotice(persona: Persona, limitMinutes: Int) -> String {
        let limit = ShameTime.formatLimit(limitMinutes)
        switch persona {
        case .realist: return "\(limit) used. Your blocked apps are closed until midnight. That's the deal you made."
        case .africanDad: return "\(limit) finished. The apps are locked. Go and do something useful with your life."
        case .toxicEx: return "\(limit), just like you promised. Funny how you need an app to keep your word."
        case .disappointedMom: return "That's your \(limit) for today, sweetie. Those apps are closed until tomorrow."
        case .bestFriend: return "\(limit) gone. Apps locked. Go text a real human. Me, ideally."
        case .genZ: return "\(limit) and it's over for today. The apps are locked, the grass is open."
        case .boss: return "\(limit) reached. Access revoked until tomorrow. Please action accordingly."
        case .futureYou: return "\(limit) done. Apps locked until midnight. Thank me later. Literally."
        case .therapist: return "\(limit) reached. The apps are closed now. Notice how that feels."
        }
    }

    // MARK: - Helpers

    private static func fill(_ line: String, minutes: Int) -> String {
        let pct = Int((Double(max(0, minutes)) / 960.0 * 100).rounded())
        return line
            .replacingOccurrences(of: "{time}", with: ShameTime.format(minutes))
            .replacingOccurrences(of: "{year}", with: days(ShameTime.daysPerYear(minutesPerDay: minutes)))
            .replacingOccurrences(of: "{pct}", with: "\(pct)%")
    }

    private static func days(_ count: Int) -> String {
        count == 1 ? "1 day" : "\(count) days"
    }

    private static func pick(from pool: [String], minutes: Int, date: Date, variant: Int) -> String {
        guard !pool.isEmpty else { return "" }
        let day = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        // Changes every 30 minutes of usage and every day, but stays stable in between.
        let seed = day &* 31 &+ (minutes / 30) &* 7 &+ variant
        let index = ((seed % pool.count) + pool.count) % pool.count
        return pool[index]
    }

    // MARK: - Library (144 full roasts: 9 personas, 4 tiers, 4 each)

    private static let library: [Persona: [UsageTier: [String]]] = [
        .realist: [
            .light: [
                "{time}. Low for most people. Still {year} a year, gone.",
                "{time}. That's a whole movie, spent on clips you won't remember.",
                "{time}. Respectable. Keep it there and you'll get your evenings back.",
                "{time} today. Fine. Just know it adds up to {year} a year.",
            ],
            .moderate: [
                "{time}. That's {year} a year. Nobody gets those back.",
                "{time} a day is a part-time job that pays nothing.",
                "{time}. People learn a new language with that much time. You learned who's beefing with who.",
                "{time} today. {pct} of your waking day went into the screen.",
            ],
            .heavy: [
                "{time}. {pct} of your waking hours. On purpose.",
                "{time} a day adds up to {year} a year. Full days. Awake.",
                "{time}. A full workday, with no paycheck and no lunch break.",
                "{time}. Your phone got more of your attention today than anyone you love.",
            ],
            .doomed: [
                "{time}. That's {year} a year. Full days, awake.",
                "{time}. {pct} of your waking day. What's left barely counts as a day.",
                "{time}. You spend more time on this phone than you spend with your family. By a lot.",
                "{time}. The phone was the main thing you did today. That's the whole report.",
            ],
        ],
        .africanDad: [
            .light: [
                "{time} on phone. Okay. I hope the rest was spent on your books.",
                "Only {time}. Good. Now go and greet your uncle.",
                "{time}. I see you are trying. Try harder.",
                "{time}. When I was your age we didn't have phone. We had sense.",
            ],
            .moderate: [
                "{time} on phone. Is it phone that will feed you?",
                "{time}. Your mates are doing their masters. You are doing scrolling.",
                "{time}? Continue. When the phone starts paying your bills, let me know.",
                "I paid school fees for {time} of TikTok? Ehn?",
            ],
            .heavy: [
                "{time}! Is it phone that will marry you?",
                "{time}. Keep pressing it. The day I collect that phone, don't cry.",
                "{time}. You are always 'busy' when I call. Busy with what? This?",
                "{time}. I walked 10 kilometers to school so you could do this?",
            ],
            .doomed: [
                "{time}. Bring that phone. Bring it here right now.",
                "{time}. Is it phone that will take care of me in my old age?",
                "{time} on phone. Your mates are building houses. You are building screen time.",
                "{time}. Since morning you have not stood up from that chair. Is the phone paying your rent?",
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
        .disappointedMom: [
            .light: [
                "{time} today. I'm proud of you, sweetie. Now call your grandmother.",
                "Only {time}? See, I knew you had it in you. Was that so hard?",
                "{time}. Good. Maybe now you'll have time to clean your room.",
                "{time}. Not bad, honey. Have you eaten?",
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
        .bestFriend: [
            .light: [
                "{time}? Who are you and what did you do with my friend?",
                "{time}. Okay, touching grass era. I'm telling the group chat.",
                "{time}. Proud of you. Weird feeling. Don't get used to it.",
                "Only {time}. You're either in love or broke. Which one?",
            ],
            .moderate: [
                "{time}, and you still left me on read for six hours.",
                "{time}. You said you were 'locking in'. Locking into Reels?",
                "Bro. {time}. I've seen you go outside twice this month.",
                "{time}. You send me 40 reels a day and wonder why you're tired.",
            ],
            .heavy: [
                "{time}. Be honest. When did you last see the sun on purpose?",
                "{time}. You've watched strangers live more than you've lived.",
                "{time}. If scrolling burned calories you'd be shredded by now.",
                "{time}. I'm not judging. I'm screenshotting. Different thing.",
            ],
            .doomed: [
                "{time}. I'm staging an intervention and I'm bringing snacks.",
                "{time}. Your phone knows you better than I do, and I've known you since school.",
                "{time}. We need to talk. In person. You remember in person?",
                "{time}. Your phone should start paying half the rent.",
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
                "{time}. The aura loss today was actually insane.",
            ],
            .doomed: [
                "{time} of screen time is crazy work. Touch grass immediately.",
                "{time}. Your brain is officially cooked. Like, well done.",
                "{time}?? Respectfully, log off and go find a tree.",
                "{time}. This is your villain origin story and the villain is your thumb.",
            ],
        ],
        .boss: [
            .light: [
                "{time} today. Great work. Let's keep this energy going.",
                "{time}. Noted. I'll mention it in your review. Positively, for once.",
                "{time}. Love the initiative. Let's not make it a one-off.",
                "{time}. Solid. Small ask: keep it that way.",
            ],
            .moderate: [
                "Per my last email, {time} of screen time is not a deliverable.",
                "{time}. Let's circle back on where your day went.",
                "{time}. I'll assume the scrolling was research.",
                "{time}. Quick sync? It won't take long. Unlike your phone.",
            ],
            .heavy: [
                "{time}. Can we take this offline? And by this I mean your phone.",
                "{time}. Going forward, please loop me in before you lose a whole day.",
                "{time}. That's a full shift. I'd fire you, but you'd just scroll more.",
                "{time}. Not ideal. Let's put a pin in the phone. Permanently.",
            ],
            .doomed: [
                "{time}. This will be reflected in your performance review. Your life's performance review.",
                "{time}. Consider this your written warning.",
                "{time}. Your phone is crushing its targets. You, less so.",
                "{time}. We need to talk about your output. There isn't any.",
            ],
        ],
        .futureYou: [
            .light: [
                "{time}. Thanks. I actually remember today.",
                "{time}. Good. Keep doing this and I turn out fine.",
                "{time}. This is the version of you I'm proud of. Stay here.",
                "{time}. I'm writing from 2045. This was a good day.",
            ],
            .moderate: [
                "{time}. I don't remember a single video from today. Not one.",
                "{time}. I'd trade all of it for one more evening with friends.",
                "It's me, ten years older. That {time}? I want it back.",
                "{time}. You keep saying 'later'. I'm later. It didn't happen.",
            ],
            .heavy: [
                "{time}. I never got fit, never started that thing. This is why.",
                "I'd give anything for {time} of free time now. You spent it on this.",
                "{time} a day. That's {year} a year I'll never get back.",
                "{time}. I looked back for the good days. Today wasn't one.",
            ],
            .doomed: [
                "{time}. I'm you in 20 years. I have nothing to show for this. Help me.",
                "{time} a day for years. That's how I ended up like this.",
                "{time}. Every dream you had is still on the list. Thanks.",
                "{time}. Our neck hurts, by the way. It's from this.",
            ],
        ],
        .therapist: [
            .light: [
                "{time} today. How does that feel? It should feel good.",
                "{time}. That's healthy. Let's talk about what you did instead.",
                "{time}. I'm noticing progress. Are you noticing it too?",
                "{time}. You were present today. That's rarer than you think.",
            ],
            .moderate: [
                "{time}. And what were you hoping to find in there?",
                "{time}. Let's sit with that number for a second.",
                "{time}. You call it relaxing. Do you feel relaxed?",
                "{time}. What were you avoiding today?",
            ],
            .heavy: [
                "{time}. It sounds like your phone is your main relationship.",
                "{time}. What would happen if you let yourself be bored for ten minutes?",
                "{time}. You scroll because you're anxious. You're anxious because you scroll.",
                "{time}. We're out of time. Ironic, considering.",
            ],
            .doomed: [
                "{time}. I'm going to need you to say that number out loud.",
                "{time}. Who taught you that rest looks like this?",
                "{time}. Let's be honest. This stopped being a habit a while ago.",
                "{time}. That'll be $200. You can pay in screen time.",
            ],
        ],
    ]

    private static func shortRoasts(for persona: Persona, tier: UsageTier) -> [String] {
        switch (persona, tier) {
        case (.realist, .light): ["NOT BAD. YET", "KEEP IT HERE"]
        case (.realist, .moderate): ["PART-TIME JOB", "DO THE MATH"]
        case (.realist, .heavy): ["FULL WORKDAY", "NO PAYCHECK"]
        case (.realist, .doomed): ["LIFE, LEAKING", "CHECK THE MATH"]
        case (.africanDad, .light): ["GO AND READ", "TRY HARDER"]
        case (.africanDad, .moderate): ["IS IT PHONE?", "WILL IT FEED U?"]
        case (.africanDad, .heavy): ["DON'T TRY ME", "BRING THAT PHONE"]
        case (.africanDad, .doomed): ["SLIPPER LOADING", "COME HERE NOW"]
        case (.toxicEx, .light): ["WHO'S THIS FOR?", "STILL STALKING?"]
        case (.toxicEx, .moderate): ["TEXT BACK THO", "TYPING... STOP"]
        case (.toxicEx, .heavy): ["CLASSIC YOU", "RED FLAG"]
        case (.toxicEx, .doomed): ["SEEK HELP", "BLOCKED"]
        case (.disappointedMom, .light): ["CALL GRANDMA", "PROUD OF YOU"]
        case (.disappointedMom, .moderate): ["DINNER'S COLD", "I'M NOT MAD"]
        case (.disappointedMom, .heavy): ["SO DISAPPOINTED", "GO OUTSIDE"]
        case (.disappointedMom, .doomed): ["WI-FI CHANGED", "WHERE DID I FAIL"]
        case (.bestFriend, .light): ["WHO ARE YOU?", "PROUD. WEIRD."]
        case (.bestFriend, .moderate): ["LOCKING IN??", "TEXT ME BACK"]
        case (.bestFriend, .heavy): ["SEE THE SUN", "SCREENSHOTTED"]
        case (.bestFriend, .doomed): ["INTERVENTION", "WE NEED TO TALK"]
        case (.genZ, .light): ["SLAY. STAY OFF", "MAIN CHARACTER"]
        case (.genZ, .moderate): ["GIVING MID", "CHRONICALLY ON"]
        case (.genZ, .heavy): ["CRAZY WORK", "AURA LOSS"]
        case (.genZ, .doomed): ["FULLY COOKED", "TOUCH GRASS"]
        case (.boss, .light): ["GOOD WORK", "KEEP IT UP"]
        case (.boss, .moderate): ["CIRCLE BACK", "PER MY EMAIL"]
        case (.boss, .heavy): ["NOT IDEAL", "TAKE IT OFFLINE"]
        case (.boss, .doomed): ["WRITTEN WARNING", "SEE ME"]
        case (.futureYou, .light): ["I REMEMBER THIS", "STAY LIKE THIS"]
        case (.futureYou, .moderate): ["I WANT IT BACK", "LATER NEVER CAME"]
        case (.futureYou, .heavy): ["I REGRET THIS", "GIVE IT BACK"]
        case (.futureYou, .doomed): ["HELP ME", "THIS IS WHY"]
        case (.therapist, .light): ["PROGRESS", "STAY PRESENT"]
        case (.therapist, .moderate): ["SIT WITH IT", "AVOIDING WHAT?"]
        case (.therapist, .heavy): ["BE BORED", "WHY THE PHONE?"]
        case (.therapist, .doomed): ["SAY IT OUT LOUD", "IT'S A PATTERN"]
        }
    }

    private static func nightlyNudges(for persona: Persona) -> [String] {
        switch persona {
        case .realist: [
            "Your day is done. Open the app and look at the number.",
            "Today's total is in. The math doesn't care how you feel about it.",
            "9 PM check. See where your day actually went.",
            "End of day. Time to see what the phone took.",
            "One quick look at today's number before bed.",
        ]
        case .africanDad: [
            "Come here. Let me see what you did with that phone today.",
            "Before you sleep, open this app. Now.",
            "I heard you were on phone all day. Come and explain yourself.",
            "Have you read your books today? Let's check.",
            "Bring that phone. Let me see your screen time.",
        ]
        case .toxicEx: [
            "Guess who spent all day on their phone again. I kept receipts.",
            "You had time to scroll all day but no time to text back. Come see.",
            "Your screen time called. It says you're still the problem.",
            "Don't act surprised. Open the app and look at what you did.",
            "Told you so. Open the app and see for yourself.",
        ]
        case .disappointedMom: [
            "I saw your screen time today. Come here, we need to talk.",
            "Did you eat today, or just scroll? Open up, sweetie.",
            "Sit down, sweetie. Let's look at your numbers together.",
            "Your aunties keep asking how long you were on your phone. What do I tell them?",
            "Bedtime soon. Come see what you did with your day first.",
        ]
        case .bestFriend: [
            "How bad was it today? Open up. No lying.",
            "Daily roast is ready. I'm already laughing.",
            "Check your screen time. I bet it's worse than mine.",
            "Open up. The group chat needs today's number.",
            "Bro. Come see what you did today.",
        ]
        case .genZ: [
            "Your screen time is cooked. Open the app and face it.",
            "Daily brainrot report just dropped. It's giving unemployed.",
            "Be so for real right now. Come see your screen time.",
            "No thoughts, just scrolling. Open up and see the damage, bestie.",
            "The grass waited all day. Come see how long you ignored it.",
        ]
        case .boss: [
            "End of day check-in. Please review your screen time.",
            "Quick sync on your screen time? Opening the app is mandatory.",
            "Your daily report is ready. Please review before tomorrow's standup.",
            "Friendly reminder: open the app and look at today's numbers.",
            "Circling back on today's screen time. See attached. (Open the app.)",
        ]
        case .futureYou: [
            "It's me again. Let's look at what you did with today.",
            "Before bed, check today's number. I'm keeping track.",
            "Will I remember today? Open up and let's find out.",
            "I'm you in ten years. Show me today's screen time.",
            "Today's report is in. Make me proud tomorrow.",
        ]
        case .therapist: [
            "Let's check in. How did today go with your phone?",
            "Before you sleep, look at today's number. No judgment. Some judgment.",
            "Take a breath. Then open the app and see your day.",
            "Our session is ready. Today's screen time is the topic.",
            "Notice the urge to skip this. Then open it anyway.",
        ]
        }
    }

    // MARK: - Shield copy

    private static func shieldTitles(for persona: Persona) -> [String] {
        switch persona {
        case .realist: ["LIMIT HIT. GO.", "THE MATH SAYS NO.", "YOU SET THIS RULE.", "THAT'S ENOUGH."]
        case .africanDad: ["PUT THAT PHONE DOWN.", "I SAID NO.", "ARE YOU DEAF?", "DON'T TRY ME TODAY."]
        case .toxicEx: ["BACK AGAIN? PATHETIC.", "YOU SAID YOU CHANGED.", "WE'RE DONE HERE.", "STILL OBSESSED, HUH?"]
        case .disappointedMom: ["PUT IT DOWN. NOW.", "WE TALKED ABOUT THIS.", "I SAID NO, SWEETIE.", "DON'T MAKE ME COUNT."]
        case .bestFriend: ["NAH. NOT AGAIN.", "BRO. SERIOUSLY?", "I'M TELLING THE GC.", "PUT IT DOWN, CLOWN."]
        case .genZ: ["NAH, YOU'RE COOKED.", "IT'S GIVING RELAPSE.", "NOT YOU TRYING AGAIN.", "BESTIE, NO."]
        case .boss: ["ACCESS DENIED.", "SEE ME. NOW.", "REQUEST REJECTED.", "THIS IS YOUR WARNING."]
        case .futureYou: ["STOP. IT'S ME.", "DON'T DO THIS TO ME.", "I'M BEGGING YOU.", "I REMEMBER THIS. STOP."]
        case .therapist: ["NOTICE THE URGE.", "THIS IS A PATTERN.", "WHAT ARE YOU AVOIDING?", "BE HONEST. WHY?"]
        }
    }

    /// First time the shield shows today.
    private static func shieldLines(for persona: Persona) -> [String] {
        switch persona {
        case .realist: [
            "{limit} on {app} today. Even that alone is {year} a year. You don't need more.",
            "{app} is done for today. Nothing in there will matter by tomorrow.",
            "You set {limit}. You hit {limit}. That's the deal you made with yourself.",
        ]
        case .africanDad: [
            "You finished your {limit} on {app}. Is it {app} that will pay your school fees?",
            "{app} is closed for today. If I see you trying again, that phone is mine.",
            "{limit} on {app} and you want more? Go and read your books.",
        ]
        case .toxicEx: [
            "You promised {limit} on {app}. You never keep promises. That's why I left.",
            "{limit} on {app} and you're back for more. Some people never learn. You're some people.",
            "{app} left you on read for today. Feels bad, right? Now you know.",
        ]
        case .disappointedMom: [
            "You used your {limit} on {app}. I gave you life and you gave it to {app}.",
            "{limit} on {app}, and you still haven't called me back.",
            "Your {limit} is gone. I'm not angry. I'm just going to tell everyone at church.",
        ]
        case .bestFriend: [
            "You set {limit} for {app} yourself. Nobody forced you. You're losing to your own rules.",
            "{limit} of {app} is done. I'm screenshotting this for the group chat.",
            "Bro, {app} will be there tomorrow. Your evening won't.",
        ]
        case .genZ: [
            "Your {limit} on {app} is gone. The grass is literally right there. Go.",
            "{app} said you're cooked for today. No cap.",
            "Respectfully, {limit} of {app} was already crazy work. Log off.",
        ]
        case .boss: [
            "You agreed to {limit} on {app}. It's in writing. This request is denied.",
            "{app} budget for today: spent. Overtime is not approved.",
            "Per policy, {app} is closed after {limit}. Don't make me CC your mom.",
        ]
        case .futureYou: [
            "I'm you in ten years. I don't remember one thing from {app}. Close it.",
            "You already gave {app} {limit} today. I'm still paying for it.",
            "Every time you open {app} past {limit}, I lose a bit more. Put it down.",
        ]
        case .therapist: [
            "You chose {limit} on {app} when you were thinking clearly. Trust that person, not this one.",
            "{app} is closed. Whatever you're running from is still here. Sit with it.",
            "You've had your {limit} of {app}. Opening it again won't fix whatever this is.",
        ]
        }
    }

    /// The shield showing again on the same day. `{n}` is today's attempt number.
    private static func shieldRepeatLines(for persona: Persona) -> [String] {
        switch persona {
        case .realist: [
            "Attempt {n} today. Each one is a choice. This one too.",
            "{n} tries today. {app} isn't going anywhere. Neither is the habit, unless you go.",
        ]
        case .africanDad: [
            "Attempt number {n}. Are you deaf? I said it is closed.",
            "{n} times today. Keep pressing it. Let me just find my slipper.",
        ]
        case .toxicEx: [
            "Attempt {n}. This is the most effort you've put into anything.",
            "{n} times today. You did this with my texts too. Desperate.",
        ]
        case .disappointedMom: [
            "Attempt {n}. I'm not even surprised anymore. That's the worst part.",
            "{n} times today. I raised you better than this. I think.",
        ]
        case .bestFriend: [
            "Attempt {n}. I'm not mad. I'm just never letting you forget this.",
            "{n} tries today. Imagine trying this hard at anything else.",
        ]
        case .genZ: [
            "Attempt {n}. The aura loss is actually insane.",
            "{n} times today? This is your villain arc and you're losing.",
        ]
        case .boss: [
            "Attempt {n}. This is going in your file.",
            "{n} requests today. All rejected. Take the hint.",
        ]
        case .futureYou: [
            "Attempt {n}. This is exactly the habit I never broke.",
            "{n} times today. I hoped you'd be stronger than I was.",
        ]
        case .therapist: [
            "Attempt {n}. I want you to notice that number.",
            "{n} tries today. That's a reflex now. Reflexes can be unlearned.",
        ]
        }
    }
}
