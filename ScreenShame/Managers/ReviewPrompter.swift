import Foundation

/// Decides when to ask for an App Store rating. Apple shows the system prompt at most three
/// times a year, so we only ask at good moments: right after someone buys Lifetime, or once
/// they've opened the app on three different days.
enum ReviewPrompter {
    private static var defaults: UserDefaults { AppGroup.defaults }
    private static let pendingKey = "ss.review.pending"
    private static let activeDaysKey = "ss.review.activeDays"
    private static let lastDayKey = "ss.review.lastDay"
    private static let askedForDaysKey = "ss.review.askedForDays"

    /// Called by `StoreManager` when a purchase goes through. The dashboard asks on its next appearance.
    static func askAfterPurchase() {
        defaults.set(true, forKey: pendingKey)
    }

    /// Call whenever the dashboard becomes active. Returns `true` when it's a good moment to ask.
    static func shouldAskNow() -> Bool {
        if defaults.bool(forKey: pendingKey) {
            defaults.set(false, forKey: pendingKey)
            return true
        }

        let today = SharedStore.dayKey()
        if defaults.string(forKey: lastDayKey) != today {
            defaults.set(today, forKey: lastDayKey)
            defaults.set(defaults.integer(forKey: activeDaysKey) + 1, forKey: activeDaysKey)
        }
        if defaults.integer(forKey: activeDaysKey) >= 3, !defaults.bool(forKey: askedForDaysKey) {
            defaults.set(true, forKey: askedForDaysKey)
            return true
        }
        return false
    }
}
