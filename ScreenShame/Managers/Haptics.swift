import UIKit

/// Haptic feedback helpers. Every button in the app routes through `BrutalButtonStyle`,
/// which calls `Haptics.impact()` on press.
@MainActor
enum Haptics {
    private static let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private static let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private static let notification = UINotificationFeedbackGenerator()

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .heavy) {
        switch style {
        case .rigid:
            rigid.impactOccurred()
        case .heavy:
            heavy.impactOccurred()
        default:
            UIImpactFeedbackGenerator(style: style).impactOccurred()
        }
    }

    static func success() { notification.notificationOccurred(.success) }
    static func error() { notification.notificationOccurred(.error) }
    static func warning() { notification.notificationOccurred(.warning) }
}
