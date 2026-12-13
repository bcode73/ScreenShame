import Foundation

/// Gives free users one more look at the paywall: the first time they open the app on a
/// later day than their first visit. People who come back on their own are the likeliest
/// to buy, and once is enough.
enum PaywallPrompter {
    private static var defaults: UserDefaults { AppGroup.defaults }
    private static let firstDayKey = "ss.paywall.firstDay"
    private static let comebackShownKey = "ss.paywall.comebackShown"

    /// Call when the dashboard becomes active. Returns `true` at most once per install.
    static func shouldOfferComeback(isPremium: Bool) -> Bool {
        guard !isPremium, !defaults.bool(forKey: comebackShownKey) else { return false }
        let today = SharedStore.dayKey()
        guard let firstDay = defaults.string(forKey: firstDayKey) else {
            defaults.set(today, forKey: firstDayKey)
            return false
        }
        guard firstDay != today else { return false }
        defaults.set(true, forKey: comebackShownKey)
        return true
    }
}
