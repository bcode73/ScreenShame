import Foundation

/// Typed access to state shared through the App Group.
/// Used by the app, widgets, DeviceActivity monitor, shield and report extensions.
enum SharedStore {
    private static var defaults: UserDefaults { AppGroup.defaults }

    // MARK: - Preferences

    static var hasOnboarded: Bool {
        get { defaults.bool(forKey: SharedKeys.hasOnboarded) }
        set { defaults.set(newValue, forKey: SharedKeys.hasOnboarded) }
    }

    /// The persona the user picked (may be locked on the free tier).
    static var persona: Persona {
        get { Persona(rawValue: defaults.string(forKey: SharedKeys.persona) ?? "") ?? .freeDefault }
        set { defaults.set(newValue.rawValue, forKey: SharedKeys.persona) }
    }

    /// The persona actually used for roasts, honoring the free-tier lock.
    static var effectivePersona: Persona {
        persona.isAvailable(isPremium: isPremium) ? persona : .freeDefault
    }

    static var isPremium: Bool {
        get { defaults.bool(forKey: SharedKeys.isPremium) }
        set { defaults.set(newValue, forKey: SharedKeys.isPremium) }
    }

    /// Preview mode: used on Simulator or before the Family Controls entitlement is approved.
    static var isDemoMode: Bool {
        get { defaults.bool(forKey: SharedKeys.demoMode) }
        set { defaults.set(newValue, forKey: SharedKeys.demoMode) }
    }

    static var dailyLimitMinutes: Int {
        get {
            let value = defaults.integer(forKey: SharedKeys.dailyLimitMinutes)
            return value > 0 ? value : 60
        }
        set { defaults.set(max(1, newValue), forKey: SharedKeys.dailyLimitMinutes) }
    }

    static var isBlockerEnabled: Bool {
        get { defaults.bool(forKey: SharedKeys.blockerEnabled) }
        set { defaults.set(newValue, forKey: SharedKeys.blockerEnabled) }
    }

    /// The user turned on the 9pm roast notification.
    static var nightlyRoastsEnabled: Bool {
        get { defaults.bool(forKey: SharedKeys.nightlyRoasts) }
        set { defaults.set(newValue, forKey: SharedKeys.nightlyRoasts) }
    }

    /// The daily screen time the user guessed during onboarding, in minutes (0 = no guess).
    /// The reveal compares it with the real number.
    static var guessMinutes: Int {
        get { defaults.integer(forKey: SharedKeys.guessMinutes) }
        set { defaults.set(max(0, newValue), forKey: SharedKeys.guessMinutes) }
    }

    /// The always-on adult-site filter is switched on.
    static var adultFilterEnabled: Bool {
        get { defaults.bool(forKey: SharedKeys.adultFilter) }
        set { defaults.set(newValue, forKey: SharedKeys.adultFilter) }
    }

    /// When a requested switch-off takes effect (the end of the 12-hour cooldown), or `nil`.
    static var adultFilterOffAt: Date? {
        get {
            let value = defaults.double(forKey: SharedKeys.adultFilterOffAt)
            return value > 0 ? Date(timeIntervalSince1970: value) : nil
        }
        set { defaults.set(newValue?.timeIntervalSince1970 ?? 0, forKey: SharedKeys.adultFilterOffAt) }
    }

    /// When a requested disarm takes effect (the end of the blocker's 12-hour cooldown), or `nil`.
    static var blockerOffAt: Date? {
        get {
            let value = defaults.double(forKey: SharedKeys.blockerOffAt)
            return value > 0 ? Date(timeIntervalSince1970: value) : nil
        }
        set { defaults.set(newValue?.timeIntervalSince1970 ?? 0, forKey: SharedKeys.blockerOffAt) }
    }

    /// Auto-tracking is on: a separate DeviceActivity schedule counts total screen time for the widgets.
    static var isAutoTracking: Bool {
        get { defaults.bool(forKey: SharedKeys.autoTracking) }
        set { defaults.set(newValue, forKey: SharedKeys.autoTracking) }
    }

    /// JSON-encoded selection for auto-tracking (normally "All Apps & Categories").
    static var trackingSelectionData: Data? {
        get { defaults.data(forKey: SharedKeys.trackingSelection) }
        set { defaults.set(newValue, forKey: SharedKeys.trackingSelection) }
    }

    /// Bumped by the widget's shuffle button to show a different roast.
    static var roastVariant: Int {
        get { defaults.integer(forKey: SharedKeys.roastVariant) }
        set { defaults.set(newValue, forKey: SharedKeys.roastVariant) }
    }

    /// JSON-encoded `FamilyActivitySelection` (kept as `Data` so this file has no FamilyControls dependency).
    static var selectionData: Data? {
        get { defaults.data(forKey: SharedKeys.selection) }
        set { defaults.set(newValue, forKey: SharedKeys.selection) }
    }

    // MARK: - Day keys

    static func dayKey(for date: Date = .now) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    private static func dailyValue(valueKey: String, dayKey storedDayKey: String, on date: Date) -> Int {
        guard defaults.string(forKey: storedDayKey) == dayKey(for: date) else { return 0 }
        return defaults.integer(forKey: valueKey)
    }

    // MARK: - Usage (estimated)

    /// Called by the DeviceActivity monitor every time a usage milestone is crossed.
    static func recordTrackedMinutes(_ minutes: Int, at date: Date = .now) {
        let current = trackedMinutes(on: date)
        defaults.set(dayKey(for: date), forKey: SharedKeys.trackedDay)
        defaults.set(max(current, minutes), forKey: SharedKeys.trackedMinutes)
    }

    static func resetTracking(at date: Date = .now) {
        defaults.set(dayKey(for: date), forKey: SharedKeys.trackedDay)
        defaults.set(0, forKey: SharedKeys.trackedMinutes)
    }

    static func trackedMinutes(on date: Date = .now) -> Int {
        dailyValue(valueKey: SharedKeys.trackedMinutes, dayKey: SharedKeys.trackedDay, on: date)
    }

    /// Called by the monitor as auto-tracking milestones fire: total screen time today, in
    /// 15-minute steps. Kept apart from `trackedMinutes`, which drives the blocker's limit.
    static func recordTotalMinutes(_ minutes: Int, at date: Date = .now) {
        let current = totalMinutes(on: date)
        defaults.set(dayKey(for: date), forKey: SharedKeys.totalDay)
        defaults.set(max(current, minutes), forKey: SharedKeys.totalMinutes)
    }

    static func totalMinutes(on date: Date = .now) -> Int {
        dailyValue(valueKey: SharedKeys.totalMinutes, dayKey: SharedKeys.totalDay, on: date)
    }

    /// The user's self-reported total (from the real Screen Time report, which is sandboxed
    /// and cannot be read programmatically outside the report extension).
    static func confessedMinutes(on date: Date = .now) -> Int {
        dailyValue(valueKey: SharedKeys.confessedMinutes, dayKey: SharedKeys.confessedDay, on: date)
    }

    static func setConfessedMinutes(_ minutes: Int, at date: Date = .now) {
        defaults.set(dayKey(for: date), forKey: SharedKeys.confessedDay)
        defaults.set(max(0, minutes), forKey: SharedKeys.confessedMinutes)
    }

    /// Where today's widget number comes from, so the app can say so.
    enum UsageSource {
        case nothingYet, sample, autoTracked, blocker, confessed

        var label: String {
            switch self {
            case .nothingYet: ""
            case .sample: "Sample data"
            case .autoTracked: "Auto-tracked"
            case .blocker: "From your blocked apps"
            case .confessed: "You confessed this"
            }
        }
    }

    static func usageSource(on date: Date = .now) -> UsageSource {
        if isDemoMode { return .sample }
        let confessed = confessedMinutes(on: date)
        let total = totalMinutes(on: date)
        let tracked = trackedMinutes(on: date)
        let best = max(tracked, total, confessed)
        guard best > 0 else { return .nothingYet }
        if confessed == best { return .confessed }
        if total == best { return .autoTracked }
        return .blocker
    }

    /// Minutes since midnight. Nobody can have used their phone longer than that today.
    static func minutesElapsedToday(at date: Date = .now) -> Int {
        Int(date.timeIntervalSince(Calendar.current.startOfDay(for: date)) / 60)
    }

    /// Best available estimate of today's wasted minutes.
    static func minutes(on date: Date = .now) -> Int {
        if isDemoMode { return DemoData.totalMinutes }
        return max(trackedMinutes(on: date), totalMinutes(on: date), confessedMinutes(on: date))
    }

    // MARK: - Shield stats

    /// Incremented by the ShieldAction extension when the user taps "Close App & Touch Grass".
    static func recordGrassTouch(at date: Date = .now) {
        let current = grassTouches(on: date)
        defaults.set(dayKey(for: date), forKey: SharedKeys.grassDay)
        defaults.set(current + 1, forKey: SharedKeys.grassTouches)
    }

    static func grassTouches(on date: Date = .now) -> Int {
        dailyValue(valueKey: SharedKeys.grassTouches, dayKey: SharedKeys.grassDay, on: date)
    }

    /// Counts how many times the block screen has come up today, so swiping home and
    /// reopening a blocked app escalates the same way tapping Close does. iOS can ask for
    /// the shield more than once for a single appearance, so calls that land within a few
    /// seconds of the last counted one are treated as the same appearance.
    @discardableResult
    static func recordShieldView(at date: Date = .now) -> Int {
        let current = shieldViews(on: date)
        let last = defaults.double(forKey: SharedKeys.lastShieldViewAt)
        if current > 0, last > 0, date.timeIntervalSince1970 - last < 12 {
            return current
        }
        defaults.set(dayKey(for: date), forKey: SharedKeys.shieldViewsDay)
        defaults.set(current + 1, forKey: SharedKeys.shieldViews)
        defaults.set(date.timeIntervalSince1970, forKey: SharedKeys.lastShieldViewAt)
        return current + 1
    }

    static func shieldViews(on date: Date = .now) -> Int {
        dailyValue(valueKey: SharedKeys.shieldViews, dayKey: SharedKeys.shieldViewsDay, on: date)
    }

    static func markLimitHit(at date: Date = .now) {
        defaults.set(dayKey(for: date), forKey: SharedKeys.limitHitDay)
    }

    static func limitHit(on date: Date = .now) -> Bool {
        defaults.string(forKey: SharedKeys.limitHitDay) == dayKey(for: date)
    }
}
