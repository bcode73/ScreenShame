import Foundation

/// Formatting helpers for durations shown across every surface.
enum ShameTime {
    /// `402` → `"6h 42m"`, `45` → `"45m"`, `180` → `"3h"` (never "3h 0m").
    static func format(_ minutes: Int) -> String {
        let m = max(0, minutes)
        let hours = m / 60
        let rest = m % 60
        if hours == 0 { return "\(rest)m" }
        return rest == 0 ? "\(hours)h" : "\(hours)h \(rest)m"
    }

    /// `60` → `"1h"`, `90` → `"1h 30m"`, `30` → `"30m"`. Same as `format` now.
    static func formatLimit(_ minutes: Int) -> String {
        format(minutes)
    }

    /// Days per year lost at this daily rate, e.g. 402 min/day → 102 days.
    static func daysPerYear(minutesPerDay: Int) -> Int {
        Int((Double(minutesPerDay) * 365.0 / 60.0 / 24.0).rounded())
    }

    /// Years of a waking life (16h/day over 60 more years) lost at this daily rate.
    static func wakingYearsLost(minutesPerDay: Int, remainingYears: Double = 60) -> Double {
        let fraction = Double(minutesPerDay) / (16.0 * 60.0)
        return (fraction * remainingYears * 10).rounded() / 10
    }
}

/// Fake data for Simulator / pre-entitlement preview mode.
enum DemoData {
    static let totalMinutes = 402 // 6h 42m

    static let topApps: [(name: String, minutes: Int)] = [
        ("TikTok", 148),
        ("Instagram", 97),
        ("YouTube", 71),
        ("X", 44),
        ("Reddit", 42),
    ]

    static let pickups = 137
}
