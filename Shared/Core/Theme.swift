import SwiftUI
import UIKit

/// Brutalist design tokens shared by every target.
enum Theme {
    // MARK: Colors
    static let black = Color(hex: 0x000000)
    static let bone = Color(hex: 0xF5F5F5)
    static let alarm = Color(hex: 0xFF2A2A)
    static let border = Color(hex: 0x222222)
    static let surface = Color(hex: 0x0A0A0A)
    static let dim = Color(hex: 0xF5F5F5).opacity(0.55)
    static let faint = Color(hex: 0xF5F5F5).opacity(0.3)

    // MARK: Metrics
    static let hairline: CGFloat = 1
    static let padding: CGFloat = 20

    // MARK: Typography
    /// Monospaced, used for labels, numbers and UI chrome.
    static func mono(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    /// Heavy rounded display face for headlines and giant numbers.
    static func display(_ size: CGFloat) -> Font {
        .system(size: size, weight: .heavy, design: .rounded)
    }

    /// The normal iPhone font, for sentences. Monospace is only for numbers and labels.
    static func body(_ size: CGFloat = 15, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }

    /// UIKit equivalents (Shield configuration uses UIColor).
    enum UIColors {
        static let black = UIColor(hex: 0x000000)
        static let bone = UIColor(hex: 0xF5F5F5)
        static let alarm = UIColor(hex: 0xFF2A2A)
        static let border = UIColor(hex: 0x222222)
        static let dim = UIColor(hex: 0xF5F5F5).withAlphaComponent(0.6)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}
