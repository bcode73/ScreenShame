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
    static func widgetRoast(minutes: Int, persona: Persona, date: Date = .now, variant: Int = 0) -> String {
        let full = roast(minutes: minutes, persona: persona, date: date, variant: variant)
        if full.count <= widgetMaxLength { return full }
        let fitting = roasts(for: persona, tier: UsageTier(minutes: minutes))
            .map { fill($0, minutes: minutes) }
            .filter { $0.count <= widgetMaxLength }
        if !fitting.isEmpty { return pick(from: fitting, minutes: minutes, date: date, variant: variant) }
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
        case ...1: "Close App & Get a Life"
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
        case .realist: return "\(limit) used. Your blocked apps are closed until midnight. You made this deal."
        case .dad: return "\(limit) done. The apps are locked. The garage could use some help."
        case .toxicEx: return "\(limit), like you promised. Funny how you need an app to keep your word."
        case .disappointedMom: return "That's your \(limit), sweetie. The apps are closed until tomorrow. Call me instead."
        case .bestFriend: return "\(limit) gone. Apps locked. Text a real human. Me, ideally."
        case .genZ: return "\(limit) and it's over for today. Apps locked. Go find a side quest."
        case .boss: return "\(limit) reached. Access revoked until tomorrow. Please action accordingly."
        case .futureYou: return "\(limit) done. Apps locked until midnight. You'll thank me at 60."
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

    // MARK: - Library (216 full roasts: 9 personas, 4 tiers, 6 each)

    //
    // Each style has one comic engine (the Realist turns time into a picture, the Ex makes it
    // about themselves, the Boss uses office speak on your life...). The number is already on
    // screen in huge type next to every roast, so lines only use {time} when it's the punchline.
    // Light usage still gets roasted: backhanded, never plain praise.

    private static let library: [Persona: [UsageTier: [String]]] = [
        .realist: [
            .light: [
                "Better than most people. Most people are a very low bar.",
                "That's a movie a day. A bad one, in 40-second pieces.",
                "You could have read a chapter. You read 400 comments.",
                "Still {year} a year. Smaller number, same direction.",
                "Screenshot this. It's the number you'll pretend is normal.",
                "Your thumb still scrolled further than you walked.",
            ],
            .moderate: [
                "You could have flown somewhere warm. You watched someone else fly there.",
                "That's a part-time job. Unpaid. You don't even get a lanyard.",
                "People learn a language in that time. You learned a dance you'll never do.",
                "You watched {time} of video today. Name three. Go on.",
                "Enough time to build a bookshelf. You built a watch history.",
                "That's a podcast, a walk and a nap. You got none of them.",
            ],
            .heavy: [
                "A full workday. No pay, no lunch break, no reason.",
                "You gave your phone more time than any person you love. By hours.",
                "That's {year} a year. More than all your days off, put together.",
                "{pct} of your waking day. The tax man takes less.",
                "If you'd walked this long, you'd be in the next town.",
                "The phone was the whole day. Everything else was loading.",
            ],
            .doomed: [
                "Your phone got more hours today than your sleep did.",
                "{year} a year, awake. That's a prison sentence and you're the guard.",
                "Statistically, you looked up today. Briefly.",
                "Most of your waking day. The rest went to charging it.",
                "Somewhere, a sloth just saw this number and felt better.",
                "Your phone needs a break from you. It's too polite to ask.",
            ],
        ],
        .dad: [
            .light: [
                "Not bad. I'd say I'm proud, but I don't want to jinx it.",
                "Under two hours. I've seen you do better. No I haven't, but still.",
                "Good. That means you're free to help me with the gutters.",
                "Fine. I'll tell your mother. She won't believe me either.",
                "Low number. Did you lose your charger again?",
                "Look at you. Nearly a functioning adult.",
            ],
            .moderate: [
                "I pay for that data plan. Apparently so you can ignore me in HD.",
                "Back in my day we wasted time properly. Up a tree, getting hurt.",
                "I said your name three times. Then I said it to the dog. He looked up.",
                "Your grandfather built a shed with those hands. You liked 300 videos.",
                "Your mother asked what you did today. I said 'phone'. She said 'all day?' I nodded.",
                "Is that thing glued to your hand? I'll get the WD-40.",
            ],
            .heavy: [
                "I worked 30 years so you could watch strangers unbox things?",
                "Five minutes in the doorway. You didn't even flinch.",
                "You said 'one more video' before dinner. I ate yours.",
                "Hi. It's Dad. I'm texting you from the next room. That's where we are now.",
                "I asked what you did today. You showed me your screen. I'll be in the garage.",
                "When I was your age, a feed was what you gave the chickens.",
            ],
            .doomed: [
                "I'm going to go stand in the yard for a while. Don't follow me.",
                "I'm cancelling the phone plan. You can use the landline. We don't have one.",
                "Your great-grandfather crossed an ocean so you could do this. He'd swim back.",
                "I changed the Wi-Fi password to AskYourFather. Good luck.",
                "Kid. I love you. I also own the router.",
                "I'd ask what you did today, but I already know.",
            ],
        ],
        .toxicEx: [
            .light: [
                "Only {time}? Okay. Who is it. I'm not mad. Who is it.",
                "Look at you, putting the phone down. You never did that for me.",
                "Growth looks weird on you. I preferred you miserable.",
                "Did your therapist tell you to do this? Tell them I said hi.",
                "Cute. You still watched my story though, didn't you?",
                "Low screen time, and I wasn't even there to inspire it. Rude.",
            ],
            .moderate: [
                "Hours online and not one text back. I can see you're active.",
                "You always loved that phone more than me. At least it can't leave you.",
                "Typing... stopped typing... classic you.",
                "You check my profile like it's your job. Finally, some consistency.",
                "Funny. You never had {time} for me.",
                "Your phone gets more attention than I ever did. It doesn't laugh at your jokes either.",
            ],
            .heavy: [
                "Finally, something you can commit to.",
                "Your new situationship is a phone. Honestly, it's the healthiest one you've had.",
                "This is exactly why we didn't work out. Well, this and everything else.",
                "Seen at 1am. Seen at 3am. And I was the clingy one?",
                "Imagine if you'd put this much effort into us. Actually, don't.",
                "I told everyone you'd end up like this. Being right never felt so good.",
            ],
            .doomed: [
                "Even I wasn't this obsessed with you, and I was a lot.",
                "I moved on. You moved into your phone.",
                "My new partner reads books. Actual books. Just thought you should know.",
                "Honestly? This explains so much about us.",
                "Block me if you want. Your screen time is still the bigger red flag.",
                "You're in a relationship with your phone now. It's going about as well as ours did.",
            ],
        ],
        .disappointedMom: [
            .light: [
                "Good, sweetie. Now imagine if you did this every day.",
                "Proud of you. I've told everyone. Don't make me take it back.",
                "See how nice it is when you look up? I've been here the whole time.",
                "Well done. I'd hug you, but you'd check your phone over my shoulder.",
                "Good. Now you have time to call your grandmother. She asked. Again.",
                "Wonderful. It's going on the fridge, next to your baby photos.",
            ],
            .moderate: [
                "No, it's fine. I'm fine. Go on, keep scrolling.",
                "You had time for all that, but not to text me back? Okay. Okay.",
                "Your cousin got promoted today. I'm just saying. I'm not saying anything.",
                "I pushed for 19 hours. The phone gets {time} of you and never pushed once.",
                "I raised you. The phone just showed up and took the credit.",
                "I noticed. I always notice. I'm your mother.",
            ],
            .heavy: [
                "I'm not disappointed. I'm... no, I'm disappointed.",
                "And I told the whole street you were doing so well.",
                "I carried you for nine months and you've never once looked at me like that.",
                "Your father asked if you're okay. I said ask the phone, it sees you more.",
                "I sent you a photo of the dog four hours ago. You had time. I checked.",
                "I asked for one thing for Mother's Day. Eye contact.",
            ],
            .doomed: [
                "Where did I go wrong? Was it the iPad at six? It was the iPad.",
                "I'll just sit here in the dark. Don't get up. You weren't going to anyway.",
                "I've started telling people you moved abroad. It's easier.",
                "I called your sister. She's not surprised. That's what hurts.",
                "Tell the phone it can do your laundry, since it's family now.",
                "I'm not crying. I'm cutting onions. Alone. Like always.",
            ],
        ],
        .bestFriend: [
            .light: [
                "Who are you and what did you do with my friend? Bring them back, they were funnier.",
                "Proud of you. Weird feeling. I need to lie down.",
                "Screenshotting this for the group chat. Nobody's going to believe it.",
                "Love this for you. Hate that it makes me look bad.",
                "You've got free time now, so you can finally reply to my voice notes.",
                "Low number. Don't make it your whole personality.",
            ],
            .moderate: [
                "You left me on read all afternoon and spent it here. I can count.",
                "You said you were 'locking in'. Locked into what, exactly?",
                "You send me 40 videos a day and then wonder why you're tired.",
                "We were literally at dinner together for part of that.",
                "I watched you laugh at your phone for ten minutes. Didn't send me a thing. Betrayal.",
                "Put it down and call me. A real call. With your voice.",
            ],
            .heavy: [
                "Be honest. When did you last finish a thought?",
                "You've watched strangers live more than you've lived.",
                "I timed how long you looked at me today. Eleven seconds. Total.",
                "I'm making you a phone out of cardboard. You won't notice the difference.",
                "Your screen time is a group chat topic now. You're not in that group chat.",
                "Let's go somewhere with no signal. I'm serious. I'll drive.",
            ],
            .doomed: [
                "I'm staging an intervention. I've made a slideshow.",
                "Your phone knows you better than I do, and I've known you since school.",
                "I'm coming over. Hide the charger. Actually, I'll hide it.",
                "Your phone should start paying half the rent.",
                "I've started texting your mom for updates on you. She knows nothing either.",
                "I'd roast you harder, but you'd just scroll past it.",
            ],
        ],
        .genZ: [
            .light: [
                "Under two hours. Chat, is this real?",
                "Low screen time arc. Give it two days.",
                "Look at you, having hobbies. Lowkey suspicious.",
                "Most normal day on record. We're so back. For now.",
                "Barely online today. Did someone take your phone? Blink twice.",
                "Low screen time. Who's going to keep the internet running?",
            ],
            .moderate: [
                "You're the reason apps have a 'You're all caught up' screen.",
                "You watched {time} of content and your personality is still loading.",
                "Your screen time has more lore than you do.",
                "You were on your phone during a video about being on your phone.",
                "You picked up your phone to check the time. That was hours ago.",
                "Your thumb is on a side quest and the main quest is your whole life.",
            ],
            .heavy: [
                "Your attention span just filed a missing person report.",
                "Speedrun to zero thoughts, any%. New world record.",
                "Your phone has seen more of your face than your mirror has.",
                "NPC behavior. Same loop, all day.",
                "Respectfully, log off. Disrespectfully, log off.",
                "This much screen time is a crash out in slow motion.",
            ],
            .doomed: [
                "Congrats. You've reached the end of the internet.",
                "This is your villain origin story and the villain is your thumb.",
                "Your brain is in airplane mode. Your phone isn't.",
                "Your screen time is so high it needs its own screen time.",
                "You're down bad, and it's for a phone.",
                "You've been online so long you're basically a meme. A bad one.",
            ],
        ],
        .boss: [
            .light: [
                "Good numbers. Let's not make this a one-off, okay? Thanks.",
                "Strong day. I'll mention it in your review. Briefly.",
                "Exceeds expectations. To be clear, the expectations were very low.",
                "Love the initiative. Let's see if it's still there on Monday.",
                "Nice work. I'll be taking full credit at the all-hands.",
                "Efficient. Unusual for you, but efficient.",
            ],
            .moderate: [
                "Per my last email, scrolling is not a deliverable.",
                "Let's circle back on where your afternoon went. Bring your phone. It knows.",
                "Quick sync? It'll take five minutes. Unlike your phone.",
                "I'll assume the scrolling was research. Please send the report by Friday.",
                "Bandwidth seems to be an issue. Specifically, all of it is going to your phone.",
                "Can you walk me through your process here? Slowly. With visuals.",
            ],
            .heavy: [
                "Can we take this offline? And by this, I mean you.",
                "Your phone just asked for a raise. Based on today, it deserves one.",
                "Going forward, please loop me in before you lose an entire day.",
                "I've added 'have a life' to your action items. It's overdue.",
                "Your KPIs this quarter: scroll, scroll and a little more scroll.",
                "We're doing a small restructure. Of your evenings. Effective tonight.",
            ],
            .doomed: [
                "HR has been notified. HR is your mom.",
                "Your phone is Employee of the Month again. You were also considered.",
                "Consider this your written warning. Second one. You didn't read the first.",
                "We need to talk about your output. There isn't any.",
                "We're going to have to let you go. Of the phone. Today.",
                "This will be reflected in your performance review. Your life's performance review.",
            ],
        ],
        .futureYou: [
            .light: [
                "Thanks for today. I actually remember it. Weird feeling.",
                "Good day. I'd thank you, but you'll ruin it by Thursday.",
                "This is one of maybe four good days we'll ever have. Nice.",
                "You read something today, right? Longer than a caption? Please.",
                "Keep this up and I might have a hobby. Just one. I'm not greedy.",
                "This is the version of us I liked. Briefly. Don't get comfortable.",
            ],
            .moderate: [
                "Hi, it's you at 60. We never learned guitar. We know every trending audio, though.",
                "I don't remember a single video from today. Not one.",
                "You keep saying 'later'. I'm later. It didn't happen.",
                "I checked. Nothing from today made the photo album.",
                "The grandkids asked what we did at your age. I showed them our screen time. They left.",
                "At our 50th, nobody could think of a single story about us. Thanks.",
            ],
            .heavy: [
                "Never started the business. Never learned French. Now you know why.",
                "I'd give anything for {time} of free time now. You spent it on this.",
                "We had the time. I'm the proof we didn't use it.",
                "I looked back for the good days. Today's not on the list.",
                "Our thumbs turned out great. Everything else, less so.",
                "I still have this phone. It's in a drawer. It doesn't miss you either.",
            ],
            .doomed: [
                "I'm you at 60. Our best memory is a stranger's wedding video.",
                "{year} a year, every year. We lost a decade. I counted.",
                "Every dream you have is still on the list. Thanks for that.",
                "I can't tell our years apart. They all look like this.",
                "Please. I'm begging you from the future. The future is just this, but older.",
                "I've seen how this ends. It ends with a phone and a really good chair.",
            ],
        ],
        .therapist: [
            .light: [
                "That's healthy. So why do I sense you're about to undo it?",
                "Good day. Notice how you didn't miss anything. Let that sink in.",
                "You were present today. Let's see if you can do it twice.",
                "How does it feel? Remember it. You'll need it tomorrow.",
                "Good. What did you do with the rest of the day? Be specific. I'll wait.",
                "We've been working on this for months. I'll take it.",
            ],
            .moderate: [
                "And what were you hoping to find in there?",
                "You call it relaxing. Do you feel relaxed? Take your time. Not that much time.",
                "What were you avoiding today? Besides me.",
                "Let's sit with that number for a second. Without the phone.",
                "I'm hearing a lot about your phone and very little about you.",
                "Let's try a new coping skill. It's called putting it in a drawer.",
            ],
            .heavy: [
                "We're out of time. Ironic, considering.",
                "Put the phone down. Oh. You're reading this on it.",
                "On a scale of one to ten, how often do you check it? Don't answer. Eleven.",
                "What would happen if you let yourself be bored for ten minutes? Just asking. Clinically.",
                "You say you're fine. Your screen time would like a word.",
                "No judgment. Just a lot of notes. I'm on page four.",
            ],
            .doomed: [
                "Let's be honest. This stopped being a habit a while ago.",
                "I charge by the hour. You'd be my best client.",
                "Let's make it twice a week. Maybe three. Maybe I move in.",
                "I wrote one word in my notes. It's 'yikes'.",
                "I'm going to need you to say that number out loud. Slowly.",
                "Tell me about your childhood. Quickly, before you pick it up again.",
            ],
        ],
    ]

    private static func shortRoasts(for persona: Persona, tier: UsageTier) -> [String] {
        switch (persona, tier) {
        case (.realist, .light): ["BARE MINIMUM", "LOW BAR", "STILL ADDS UP"]
        case (.realist, .moderate): ["UNPAID SHIFT", "DO THE MATH", "NAME THREE"]
        case (.realist, .heavy): ["FULL WORKDAY", "NO PAYCHECK", "HOURS GONE"]
        case (.realist, .doomed): ["SLOTH APPROVED", "LIFE, LEAKING", "IT'S A LOT"]
        case (.dad, .light): ["DON'T JINX IT", "NOT BAD, KID", "LOST CHARGER?"]
        case (.dad, .moderate): ["I PAY FOR THAT", "I SAID YOUR NAME", "WD-40 TIME"]
        case (.dad, .heavy): ["I ATE YOURS", "TO THE GARAGE", "DIDN'T FLINCH"]
        case (.dad, .doomed): ["IN THE YARD", "PLAN CANCELLED", "I OWN THE ROUTER"]
        case (.toxicEx, .light): ["WHO IS IT?", "STILL WATCHING", "GROWTH? EW"]
        case (.toxicEx, .moderate): ["TEXT BACK THO", "I SEE YOU ONLINE", "NO TIME FOR ME"]
        case (.toxicEx, .heavy): ["COMMIT TO THAT", "CLASSIC YOU", "SO CLINGY"]
        case (.toxicEx, .doomed): ["I MOVED ON", "BIGGER RED FLAG", "EXPLAINS A LOT"]
        case (.disappointedMom, .light): ["PROUD. FOR NOW", "CALL GRANDMA", "ON THE FRIDGE"]
        case (.disappointedMom, .moderate): ["I'M FINE.", "I NOTICED", "ASK YOUR COUSIN"]
        case (.disappointedMom, .heavy): ["DISAPPOINTED", "TOLD THE STREET", "EYE CONTACT?"]
        case (.disappointedMom, .doomed): ["IT WAS THE IPAD", "MOVED ABROAD?", "IN THE DARK"]
        case (.bestFriend, .light): ["WHO ARE YOU?", "SCREENSHOTTED", "PROUD. WEIRD."]
        case (.bestFriend, .moderate): ["LOCKING IN??", "TEXT ME BACK", "SEND IT TO ME"]
        case (.bestFriend, .heavy): ["FINISH A THOUGHT", "I'M TELLING", "I'LL DRIVE"]
        case (.bestFriend, .doomed): ["INTERVENTION", "HIDE THE CHARGER", "SLIDESHOW READY"]
        case (.genZ, .light): ["IS THIS REAL?", "SUSPICIOUS", "BLINK TWICE"]
        case (.genZ, .moderate): ["ALL CAUGHT UP", "STILL LOADING", "SIDE QUEST"]
        case (.genZ, .heavy): ["NPC MODE", "LOG OFF", "ANY% RUN"]
        case (.genZ, .doomed): ["END OF INTERNET", "DOWN BAD", "AIRPLANE BRAIN"]
        case (.boss, .light): ["ONE-OFF?", "NOTED", "LOW EXPECTATIONS"]
        case (.boss, .moderate): ["CIRCLE BACK", "PER MY EMAIL", "QUICK SYNC"]
        case (.boss, .heavy): ["TAKE IT OFFLINE", "ACTION ITEM", "RESTRUCTURING"]
        case (.boss, .doomed): ["WRITTEN WARNING", "SEE ME", "HR NOTIFIED"]
        case (.futureYou, .light): ["I REMEMBER THIS", "DON'T RUIN IT", "ONE GOOD DAY"]
        case (.futureYou, .moderate): ["LATER NEVER CAME", "I WANT IT BACK", "NOT IN THE ALBUM"]
        case (.futureYou, .heavy): ["THIS IS WHY", "GIVE IT BACK", "NOT ON THE LIST"]
        case (.futureYou, .doomed): ["HELP ME", "WE LOST A DECADE", "SEEN THE ENDING"]
        case (.therapist, .light): ["DO IT TWICE", "REMEMBER THIS", "PROGRESS?"]
        case (.therapist, .moderate): ["FIND IT YET?", "AVOIDING WHAT?", "SIT WITH IT"]
        case (.therapist, .heavy): ["OUT OF TIME", "SAY MORE", "MANY NOTES"]
        case (.therapist, .doomed): ["SAY IT ALOUD", "YIKES", "TWICE A WEEK"]
        }
    }

    private static func nightlyNudges(for persona: Persona) -> [String] {
        switch persona {
        case .realist: [
            "Today's number is in. It doesn't care how your day felt.",
            "9 PM. Time to see where the day actually went.",
            "The numbers are in. Sit down first.",
            "Quick look at today's total, before you lie about it tomorrow.",
            "End of day. One tap to see what the phone took.",
        ]
        case .dad: [
            "Hey kid. Come show me your screen time. Now, please.",
            "I'm not paying for that data plan for nothing. Let's see the damage.",
            "Your mother says you were on it all day. Prove her wrong. You can't.",
            "Before bed, open the app. I'll be in the garage, pretending I'm fine.",
            "I've seen the phone bill. Now let's see the screen time.",
        ]
        case .toxicEx: [
            "Guess who was on their phone all day. I kept receipts.",
            "No time to text back, but all day to scroll? Come look.",
            "I already know your number. Open up and see what I know.",
            "Don't act surprised. Just open the app.",
            "Told you so. Come see for yourself.",
        ]
        case .disappointedMom: [
            "I saw your screen time. Come here. Sit down.",
            "Sit with me, sweetie. Let's look at your number together.",
            "Your aunt keeps asking about you. What should I tell her?",
            "Bedtime soon. Come see what you did with your day first.",
            "I'm not saying anything. Just open the app. I'm not saying anything.",
        ]
        case .bestFriend: [
            "How bad was it today? Open up. No lying.",
            "Your daily roast is ready. I'm already laughing.",
            "The group chat needs today's number. Don't make me guess.",
            "Bet yours is worse than mine. Open up.",
            "Bro. Come see what you did today.",
        ]
        case .genZ: [
            "Your screen time just dropped. Chat, it's bad.",
            "Daily report is in. Brace yourself, for real.",
            "Be so for real right now and check your screen time.",
            "New episode of your screen time is out. Spoiler: it's long.",
            "Lore update just dropped. Open the app.",
        ]
        case .boss: [
            "End of day check-in. Please review your screen time.",
            "Quick sync on today's numbers? Not optional.",
            "Your daily report is ready. Please review before tomorrow's standup.",
            "Friendly reminder to look at today's screen time. Friendly for now.",
            "Circling back on today's screen time. See attached. It's the app.",
        ]
        case .futureYou: [
            "It's me again. Let's see what you did with today.",
            "Before bed, check today's number. I'm keeping score.",
            "Will I remember today? Open up and let's find out.",
            "Hi, it's you at 60. Show me today's screen time. Be gentle.",
            "Today's report is in. Make me proud tomorrow, at least.",
        ]
        case .therapist: [
            "Let's check in. How did today go with your phone?",
            "Before you sleep, look at today's number. No judgment. Some judgment.",
            "Our session is ready. Today's topic is your screen time.",
            "Notice the urge to ignore this. Then open it anyway.",
            "Take a breath. Then let's look at the day together.",
        ]
        }
    }

    // MARK: - Shield copy

    private static func shieldTitles(for persona: Persona) -> [String] {
        switch persona {
        case .realist: ["LIMIT HIT. THAT'S IT.", "YOU SET THIS RULE.", "THE MATH SAYS NO.", "NOTHING NEW IN THERE."]
        case .dad: ["PUT IT DOWN, KID.", "WHAT DID I JUST SAY?", "NOT IN THIS HOUSE.", "I'M COUNTING TO THREE."]
        case .toxicEx: ["BACK AGAIN? CUTE.", "YOU SAID YOU CHANGED.", "WE'RE DONE HERE.", "STILL OBSESSED, HUH?"]
        case .disappointedMom: ["WE TALKED ABOUT THIS.", "I SAID NO, SWEETIE.", "AFTER EVERYTHING?", "I'M NOT ASKING TWICE."]
        case .bestFriend: ["NAH. NOT AGAIN.", "BRO. SERIOUSLY?", "I'M TELLING THE CHAT.", "PUT IT DOWN, CLOWN."]
        case .genZ: ["CHAT, THEY'RE BACK.", "RELAPSE ARC.", "BE SO FOR REAL.", "SAME LOOP, NPC."]
        case .boss: ["ACCESS DENIED.", "SEE ME. NOW.", "REQUEST REJECTED.", "THIS IS GOING ON FILE."]
        case .futureYou: ["STOP. IT'S ME.", "I REMEMBER THIS. STOP.", "DON'T DO THIS TO US.", "I'M BEGGING YOU."]
        case .therapist: ["NOTICE THE URGE.", "THIS IS A PATTERN.", "WHAT ARE YOU AVOIDING?", "LET'S PAUSE HERE."]
        }
    }

    /// First time the shield shows today.
    private static func shieldLines(for persona: Persona) -> [String] {
        switch persona {
        case .realist: [
            "You gave {app} {limit} today. That's {year} a year, and you wanted more.",
            "{app} is closed until tomorrow. Nothing in there will matter by then.",
            "You set {limit} for {app}. You hit {limit}. This is the deal you made.",
        ]
        case .dad: [
            "That's your {limit} of {app}. I'm not paying for overtime.",
            "{app} is done for today. The dishes aren't. Off you go.",
            "{limit} of {app} and you want more? Not in this house.",
        ]
        case .toxicEx: [
            "You promised {limit} on {app}. You never kept a promise to me either.",
            "{limit} on {app} and you're back for more. Some people never learn. You're some people.",
            "{app} left you on read until tomorrow. Feels bad, right? Now you know.",
        ]
        case .disappointedMom: [
            "I gave you life, and you gave {limit} of it to {app}.",
            "{limit} on {app}, and you still haven't called me back.",
            "That's your {limit} of {app}. I'm not angry. I'm telling your aunt.",
        ]
        case .bestFriend: [
            "You set {limit} for {app} yourself. You're losing to your own rules.",
            "{limit} of {app}, done. Screenshotting this for the group chat.",
            "{app} will be there tomorrow. Your evening won't. Go.",
        ]
        case .genZ: [
            "Your {limit} of {app} is gone. Chat, they tried to open it anyway.",
            "{app} is closed. Respectfully, go find a side quest.",
            "{limit} of {app} was already a lot. Log off, for real.",
        ]
        case .boss: [
            "You agreed to {limit} on {app}. It's in writing. Request denied.",
            "{app} budget for today: spent. Overtime is not approved.",
            "Per policy, {app} is closed after {limit}. Don't make me CC your mom.",
        ]
        case .futureYou: [
            "I'm you at 60. I don't remember one thing from {app}. Close it.",
            "You already gave {app} {limit} today. I'm still paying for it.",
            "Every time you open {app} past {limit}, I lose another hobby. Put it down.",
        ]
        case .therapist: [
            "You chose {limit} on {app} on a calmer day. That version of you was right.",
            "{app} is closed. Whatever you're avoiding is still here. Let's sit with it.",
            "You've had your {limit} of {app}. Opening it again won't fix whatever this is.",
        ]
        }
    }

    /// The shield showing again on the same day. `{n}` is today's attempt number.
    private static func shieldRepeatLines(for persona: Persona) -> [String] {
        switch persona {
        case .realist: [
            "Attempt {n}. {app} hasn't changed since you last checked.",
            "{n} tries today. Each one is a choice. So is this one.",
            "Attempt {n}. Same app, same answer.",
        ]
        case .dad: [
            "Attempt {n}. What did I just say?",
            "{n} times today. Keep it up and the router sleeps in my room.",
            "Attempt {n}. I'm writing these down, you know.",
        ]
        case .toxicEx: [
            "Attempt {n}. This is the most effort you've put into anything.",
            "{n} times today. You did this with my texts too. Desperate.",
            "Attempt {n}. Begging looks bad on you.",
        ]
        case .disappointedMom: [
            "Attempt {n}. I'm not even surprised anymore. That's the worst part.",
            "{n} times today. I raised you better than this. I think.",
            "Attempt {n}. Your cousin stopped after one.",
        ]
        case .bestFriend: [
            "Attempt {n}. I'm never letting you forget this.",
            "{n} tries today. Imagine trying this hard at anything else.",
            "Attempt {n}. The group chat is placing bets.",
        ]
        case .genZ: [
            "Attempt {n}. This is your villain arc and you're losing.",
            "{n} times today. Lowkey embarrassing. Highkey, too.",
            "Attempt {n}. The NPC dialogue isn't changing.",
        ]
        case .boss: [
            "Attempt {n}. This is going in your file.",
            "{n} requests today. All rejected. Take the hint.",
            "Attempt {n}. Please stop replying all to {app}.",
        ]
        case .futureYou: [
            "Attempt {n}. This is exactly the habit I never broke.",
            "{n} times today. I hoped you'd be stronger than I was.",
            "Attempt {n}. I can hear you doing this from the future.",
        ]
        case .therapist: [
            "Attempt {n}. I want you to notice that number.",
            "{n} tries today. That's a reflex now. Reflexes can be unlearned.",
            "Attempt {n}. What do you think is in there this time?",
        ]
        }
    }
}
