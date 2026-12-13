import Foundation

/// The roast personality that voices every message in the app, widgets and shield.
/// Declaration order is the order shown in the picker.
enum Persona: String, CaseIterable, Identifiable, Codable {
    case realist
    case africanDad
    case toxicEx
    case disappointedMom
    case bestFriend
    case genZ
    case boss
    case futureYou
    case therapist

    var id: String { rawValue }

    /// The only persona available on the free tier.
    static let freeDefault: Persona = .realist

    var displayName: String {
        switch self {
        case .realist: "The Realist"
        case .africanDad: "African Dad"
        case .toxicEx: "Toxic Ex"
        case .disappointedMom: "Disappointed Mom"
        case .bestFriend: "Brutal Best Friend"
        case .genZ: "Gen-Z Brainrot"
        case .boss: "Passive-Aggressive Boss"
        case .futureYou: "Future You"
        case .therapist: "The Therapist"
        }
    }

    /// Fits a widget corner or a small picker tile.
    var shortName: String {
        switch self {
        case .realist: "REALIST"
        case .africanDad: "DAD"
        case .toxicEx: "THE EX"
        case .disappointedMom: "MOM"
        case .bestFriend: "BFF"
        case .genZ: "BRAINROT"
        case .boss: "BOSS"
        case .futureYou: "FUTURE YOU"
        case .therapist: "THERAPIST"
        }
    }

    /// How a sentence refers to the persona: "Let Mom check on you", "Keep the Realist on your case".
    var callName: String {
        switch self {
        case .realist: "the Realist"
        case .africanDad: "Dad"
        case .toxicEx: "your ex"
        case .disappointedMom: "Mom"
        case .bestFriend: "your best friend"
        case .genZ: "Brainrot"
        case .boss: "your boss"
        case .futureYou: "Future You"
        case .therapist: "your therapist"
        }
    }

    /// `callName` at the start of a sentence: "Your ex checks in every night at 9."
    var callNameCapitalized: String { callName.prefix(1).uppercased() + callName.dropFirst() }

    var emoji: String {
        switch self {
        case .realist: "🧮"
        case .africanDad: "🩴"
        case .toxicEx: "💔"
        case .disappointedMom: "🥲"
        case .bestFriend: "🫵"
        case .genZ: "🧠"
        case .boss: "💼"
        case .futureYou: "⏳"
        case .therapist: "🛋️"
        }
    }

    var tagline: String {
        switch self {
        case .realist: "Just the math. It hurts more."
        case .africanDad: "Paid your school fees for this?"
        case .toxicEx: "Petty, and somehow always right."
        case .disappointedMom: "Sighs loudly and tells your aunties."
        case .bestFriend: "Loves you. Screenshots everything."
        case .genZ: "Speaks fluent brainrot with no filter."
        case .boss: "Per my last email, put it down."
        case .futureYou: "Writing from 2045. Has regrets."
        case .therapist: "Calm voice. Devastating questions."
        }
    }

    var sampleRoast: String {
        switch self {
        case .realist: "6h 42m. That's 102 days a year. Full days, awake."
        case .africanDad: "6h 42m on phone. Is it phone that will feed you?"
        case .toxicEx: "Ignoring my texts just to spend 6h 42m on TikTok? Classic."
        case .disappointedMom: "I'm not mad, just disappointed you spent 6h 42m staring at pixels."
        case .bestFriend: "6h 42m, and you still left me on read. Make it make sense."
        case .genZ: "6h 42m of screen time is crazy work. Touch grass immediately."
        case .boss: "Per my last email, 6h 42m of screen time is not a deliverable."
        case .futureYou: "It's me, ten years older. That 6h 42m? I don't remember any of it."
        case .therapist: "6h 42m. What were you hoping to find in there?"
        }
    }

    var isFree: Bool { self == Persona.freeDefault }

    func isAvailable(isPremium: Bool) -> Bool { isPremium || isFree }
}
