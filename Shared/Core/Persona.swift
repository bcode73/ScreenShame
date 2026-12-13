import Foundation

/// The roast personality that voices every message in the app, widgets and shield.
/// Declaration order is the order shown in the picker.
enum Persona: String, CaseIterable, Identifiable, Codable {
    case realist
    case toxicEx
    case bestFriend
    case genZ
    case disappointedMom
    case dad
    case boss
    case futureYou
    case therapist

    var id: String { rawValue }

    /// The only persona available on the free tier.
    static let freeDefault: Persona = .realist

    var displayName: String {
        switch self {
        case .realist: "The Realist"
        case .dad: "Unimpressed Dad"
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
        case .dad: "DAD"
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
        case .dad: "Dad"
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
        case .dad: "🧔"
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
        case .dad: "Pays the phone bill. Has notes."
        case .toxicEx: "Petty, and somehow always right."
        case .disappointedMom: "Sighs loudly and tells the whole family."
        case .bestFriend: "Loves you. Screenshots everything."
        case .genZ: "Speaks fluent brainrot with no filter."
        case .boss: "Per my last email, put it down."
        case .futureYou: "You at 60. Has regrets."
        case .therapist: "Calm voice. Devastating questions."
        }
    }

    var sampleRoast: String {
        switch self {
        case .realist: "Your phone got more hours today than your sleep did."
        case .dad: "I'm going to go stand in the yard for a while. Don't follow me."
        case .toxicEx: "I moved on. You moved into your phone."
        case .disappointedMom: "Where did I go wrong? Was it the iPad at six? It was the iPad."
        case .bestFriend: "I'm staging an intervention. I've made a slideshow."
        case .genZ: "This is your villain origin story and the villain is your thumb."
        case .boss: "Your phone is Employee of the Month again. You were also considered."
        case .futureYou: "I'm you at 60. Our best memory is a stranger's wedding video."
        case .therapist: "I charge by the hour. You'd be my best client."
        }
    }

    var isFree: Bool { self == Persona.freeDefault }

    func isAvailable(isPremium: Bool) -> Bool { isPremium || isFree }
}
