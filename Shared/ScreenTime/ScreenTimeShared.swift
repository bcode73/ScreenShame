import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings

// Compiled into: ScreenShame (app), ScreenShameMonitor.

extension ManagedSettingsStore.Name {
    /// Named store so ScreenShame's shields never collide with other settings.
    static let screenShame = Self("com.screenshame.store")
    /// Separate store so the adult-site filter stays on when the blocker is disarmed.
    static let adultFilter = Self("com.screenshame.adultfilter")
}

extension DeviceActivityName {
    /// The repeating all-day schedule.
    static let daily = Self("com.screenshame.daily")
    /// Auto-tracking for widgets: milestones over everything the user picked, no blocking.
    static let tracking = Self("com.screenshame.tracking")
    /// One-shot wake-ups at the end of a 12-hour cooldown, so the monitor can finish it
    /// even if the app stays closed.
    static let blockerDisarm = Self("com.screenshame.blockerDisarm")
    static let adultFilterOff = Self("com.screenshame.adultFilterOff")
}

extension DeviceActivityEvent.Name {
    /// Fired when the user's daily limit on selected apps is reached → shields go up.
    static let limitReached = Self("com.screenshame.limit")

    private static let milestonePrefix = "com.screenshame.milestone."

    /// Fired at fixed usage increments to estimate today's usage for widgets.
    static func milestone(_ minutes: Int) -> Self { Self(milestonePrefix + String(minutes)) }

    /// Minutes encoded in a milestone event name, or `nil` for other events.
    var milestoneMinutes: Int? {
        guard rawValue.hasPrefix(Self.milestonePrefix) else { return nil }
        return Int(rawValue.dropFirst(Self.milestonePrefix.count))
    }
}

/// Usage milestones registered with DeviceActivityCenter. Each crossing writes the
/// new estimate to the App Group so widgets can display "live" screen time.
enum MilestonePlan {
    static let stepMinutes = 15
    static let maxMinutes = 12 * 60
    static var all: [Int] { Array(stride(from: stepMinutes, through: maxMinutes, by: stepMinutes)) }
}

/// Persists the `FamilyActivitySelection` (opaque tokens) in the App Group.
enum SelectionStore {
    static func load() -> FamilyActivitySelection {
        guard let data = SharedStore.selectionData,
              let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
        else { return FamilyActivitySelection() }
        return selection
    }

    static func save(_ selection: FamilyActivitySelection) {
        SharedStore.selectionData = try? JSONEncoder().encode(selection)
    }
}

/// The auto-tracking selection, stored apart from the blocker's.
enum TrackingSelectionStore {
    static func load() -> FamilyActivitySelection {
        guard let data = SharedStore.trackingSelectionData,
              let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
        else { return FamilyActivitySelection() }
        return selection
    }

    static func save(_ selection: FamilyActivitySelection) {
        SharedStore.trackingSelectionData = try? JSONEncoder().encode(selection)
    }
}

extension FamilyActivitySelection {
    var isEmptySelection: Bool {
        applicationTokens.isEmpty && categoryTokens.isEmpty && webDomainTokens.isEmpty
    }

    /// Blocks at least everything `other` blocks (it may block more).
    func covers(_ other: FamilyActivitySelection) -> Bool {
        other.applicationTokens.isSubset(of: applicationTokens)
            && other.categoryTokens.isSubset(of: categoryTokens)
            && other.webDomainTokens.isSubset(of: webDomainTokens)
    }

    func hasSameTargets(as other: FamilyActivitySelection) -> Bool {
        covers(other) && other.covers(self)
    }
}

/// A non-repeating DeviceActivity schedule used as an alarm clock: the monitor's
/// `intervalDidStart` runs at `date`, even when the app is closed. Best effort: if iOS
/// refuses the schedule, the app finishes the job the next time it opens.
enum CooldownWake {
    /// Extra time allowed when the monitor wakes a little before the exact second.
    static let slack: TimeInterval = 120

    static func schedule(_ name: DeviceActivityName, at date: Date) {
        let calendar = Calendar.current
        // Round up to the next whole minute so the wake is never early.
        let start = Date(timeIntervalSince1970: (date.timeIntervalSince1970 / 60).rounded(.up) * 60)
        let end = start.addingTimeInterval(30 * 60)
        let fields: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute]
        let schedule = DeviceActivitySchedule(
            intervalStart: calendar.dateComponents(fields, from: start),
            intervalEnd: calendar.dateComponents(fields, from: end),
            repeats: false
        )
        let center = DeviceActivityCenter()
        center.stopMonitoring([name])
        try? center.startMonitoring(name, during: schedule)
    }

    static func cancel(_ name: DeviceActivityName) {
        DeviceActivityCenter().stopMonitoring([name])
    }
}

/// Disarming the blocker waits out a 12-hour cooldown, like the adult filter, so the
/// blocker can't be switched off in the moment it's needed most.
enum BlockerDisarm {
    static let cooldown: TimeInterval = 12 * 60 * 60

    /// Disarms once a requested cooldown has run out. Called when the app comes to the
    /// foreground and by the monitor. Returns `true` if it disarmed.
    @discardableResult
    static func finishIfDue(now: Date = .now) -> Bool {
        guard let offAt = SharedStore.blockerOffAt, offAt <= now else { return false }
        guard SharedStore.isBlockerEnabled else {
            SharedStore.blockerOffAt = nil
            return false
        }
        disarmNow()
        return true
    }

    /// Takes the blocker down at once. Only for the end of the cooldown and for refunds.
    static func disarmNow() {
        DeviceActivityCenter().stopMonitoring([.daily, .blockerDisarm])
        ShieldController.clearShields()
        SharedStore.isBlockerEnabled = false
        SharedStore.blockerOffAt = nil
    }
}

/// Always-on adult-site filter, using Apple's built-in adult content filter (the same one as
/// Screen Time's "Limit Adult Websites"). Switching it on is instant. Switching it off waits
/// out a 12-hour cooldown, so a late-night urge can't undo it on the spot.
enum AdultFilter {
    static let cooldown: TimeInterval = 12 * 60 * 60

    static func apply() {
        ManagedSettingsStore(named: .adultFilter).webContent.blockedByFilter = .auto()
    }

    static func remove() {
        ManagedSettingsStore(named: .adultFilter).clearAllSettings()
    }

    /// Lifts the filter once a requested cooldown has run out. Called when the app comes to
    /// the foreground and by the monitor. Returns `true` if it switched off.
    @discardableResult
    static func finishTurnOffIfDue(now: Date = .now) -> Bool {
        guard SharedStore.adultFilterEnabled,
              let offAt = SharedStore.adultFilterOffAt,
              offAt <= now else { return false }
        remove()
        SharedStore.adultFilterEnabled = false
        SharedStore.adultFilterOffAt = nil
        CooldownWake.cancel(.adultFilterOff)
        return true
    }
}

/// Applies / removes the shields in the named ManagedSettingsStore.
enum ShieldController {
    static func applyShields(for selection: FamilyActivitySelection = SelectionStore.load()) {
        let store = ManagedSettingsStore(named: .screenShame)
        store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
        store.shield.applicationCategories = selection.categoryTokens.isEmpty
            ? nil
            : .specific(selection.categoryTokens)
        store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
        store.shield.webDomainCategories = selection.categoryTokens.isEmpty
            ? nil
            : .specific(selection.categoryTokens)
    }

    static func clearShields() {
        ManagedSettingsStore(named: .screenShame).clearAllSettings()
    }
}
