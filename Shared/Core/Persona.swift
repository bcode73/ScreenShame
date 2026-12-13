import Foundation

/// The roast personality that voices every message in the app, widgets and shield.
enum Persona: String, CaseIterable, Identifiable, Codable {
    case drillSergeant
    case disappointedMom
    case toxicEx
    case genZ

    var id: String { rawValue }

    /// The only persona available on the free tier.
    static let freeDefault: Persona = .drillSergeant

    var displayName: String {
        switch self {
        case .drillSergeant: "Brutal Drill Sergeant"
        case .disappointedMom: "Disappointed Mom"
        case .toxicEx: "Toxic Ex"
        case .genZ: "Gen-Z Brainrot"
        }
    }

    var shortName: String {
        switch self {
        case .drillSergeant: "SARGE"
        case .disappointedMom: "MOM"
        case .toxicEx: "THE EX"
        case .genZ: "BRAINROT"
        }
    }

    var emoji: String {
        switch self {
        case .drillSergeant: "🪖"
        case .disappointedMom: "🥲"
        case .toxicEx: "💔"
        case .genZ: "🧠"
        }
    }

    var tagline: String {
        switch self {
        case .drillSergeant: "Yells first, counts your push-ups after."
        case .disappointedMom: "Sighs loudly and tells your aunties."
        case .toxicEx: "Petty, and somehow always right."
        case .genZ: "Speaks fluent brainrot with no filter."
        }
    }

    var sampleRoast: String {
        switch self {
        case .drillSergeant: "6h 42m? Drop and give me 50, you pathetic thumb-scroller."
        case .disappointedMom: "I’m not mad, just disappointed you spent 7 hours staring at pixels."
        case .toxicEx: "Ignoring my texts just to spend 5 hours on TikTok? Classic."
        case .genZ: "8 hours of screen time is crazy work. Touch grass immediately."
        }
    }

    var isFree: Bool { self == Persona.freeDefault }

    func isAvailable(isPremium: Bool) -> Bool { isPremium || isFree }
}
