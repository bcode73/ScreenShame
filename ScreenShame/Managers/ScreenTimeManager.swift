import Combine
import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings
import Observation
import UserNotifications
import WidgetKit

/// Wraps FamilyControls authorization, the app selection, and DeviceActivity monitoring.
@MainActor
@Observable
final class ScreenTimeManager {

    enum ScreenTimeError: LocalizedError {
        case notAuthorized
        case emptySelection
        case premiumRequired
        case monitoringFailed(String)

        var errorDescription: String? {
            switch self {
            case .notAuthorized: "Screen Time access isn't granted. Enable it in Settings › Screen Time."
            case .emptySelection: "Pick at least one app, category or website to block."
            case .premiumRequired: "Live blocking is part of Lifetime Shame."
            case .monitoringFailed(let reason): "Couldn't start the blocker: \(reason)"
            }
        }
    }

    static let limitOptions: [Int] = [15, 30, 60, 120, 180]

    private(set) var authorizationStatus: AuthorizationStatus
    private(set) var isDemoMode: Bool
    private(set) var isBlockerEnabled: Bool
    /// End of the 12-hour cooldown after the user asked to disarm the blocker.
    private(set) var blockerOffAt: Date?
    private(set) var isAdultFilterOn: Bool
    /// End of the 12-hour cooldown after the user asked to switch the adult filter off.
    private(set) var adultFilterOffAt: Date?
    var lastError: String?

    var selection: FamilyActivitySelection {
        didSet {
            SelectionStore.save(selection)
            if isBlockerEnabled { restartMonitoringSilently() }
        }
    }

    /// What auto-tracking counts. Normally "All Apps & Categories".
    var trackingSelection: FamilyActivitySelection {
        didSet { TrackingSelectionStore.save(trackingSelection) }
    }

    private(set) var isAutoTracking: Bool

    var dailyLimitMinutes: Int {
        didSet {
            SharedStore.dailyLimitMinutes = dailyLimitMinutes
            if isBlockerEnabled { restartMonitoringSilently() }
        }
    }

    @ObservationIgnored private let center = DeviceActivityCenter()

    static var isSimulator: Bool {
        #if targetEnvironment(simulator)
        true
        #else
        false
        #endif
    }

    init() {
        authorizationStatus = AuthorizationCenter.shared.authorizationStatus
        isDemoMode = SharedStore.isDemoMode || Self.isSimulator
        BlockerDisarm.finishIfDue()
        isBlockerEnabled = SharedStore.isBlockerEnabled
        blockerOffAt = SharedStore.blockerOffAt
        AdultFilter.finishTurnOffIfDue()
        isAdultFilterOn = SharedStore.adultFilterEnabled
        adultFilterOffAt = SharedStore.adultFilterOffAt
        selection = SelectionStore.load()
        trackingSelection = TrackingSelectionStore.load()
        isAutoTracking = SharedStore.isAutoTracking
        dailyLimitMinutes = SharedStore.dailyLimitMinutes
        if Self.isSimulator { SharedStore.isDemoMode = true }

        // The status read at launch can lag behind the real one, so follow Apple's publisher.
        Task { [weak self] in
            for await status in AuthorizationCenter.shared.$authorizationStatus.values {
                guard let self else { return }
                self.authorizationStatus = status
            }
        }
    }

    // MARK: - Authorization

    var isAuthorized: Bool { authorizationStatus == .approved }

    /// Requests individual (self-managed) Family Controls authorization.
    /// Returns `true` on approval. On failure (Simulator, missing entitlement), callers
    /// can fall back to preview mode via `enableDemoMode()`.
    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            authorizationStatus = AuthorizationCenter.shared.authorizationStatus
            if isAuthorized && !Self.isSimulator { setDemoMode(false) }
            lastError = nil
            return isAuthorized
        } catch {
            authorizationStatus = AuthorizationCenter.shared.authorizationStatus
            // iOS sometimes throws even though the user tapped Allow. Trust the status.
            if isAuthorized {
                if !Self.isSimulator { setDemoMode(false) }
                lastError = nil
                return true
            }
            lastError = Self.describe(error)
            return false
        }
    }

    func refreshAuthorizationStatus() {
        authorizationStatus = AuthorizationCenter.shared.authorizationStatus
    }

    /// Re-reads flags that can change outside this object: a refund tears the blocker down
    /// through `tearDownBlockingIfNeeded()`, which only touches the App Group.
    func reloadSharedState() {
        if BlockerDisarm.finishIfDue() { WidgetCenter.shared.reloadAllTimelines() }
        isBlockerEnabled = SharedStore.isBlockerEnabled
        blockerOffAt = SharedStore.blockerOffAt
        isDemoMode = SharedStore.isDemoMode || Self.isSimulator
        AdultFilter.finishTurnOffIfDue()
        isAdultFilterOn = SharedStore.adultFilterEnabled
        adultFilterOffAt = SharedStore.adultFilterOffAt
    }

    func enableDemoMode() { setDemoMode(true) }

    func setDemoMode(_ enabled: Bool) {
        let value = enabled || Self.isSimulator
        isDemoMode = value
        SharedStore.isDemoMode = value
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: - Selection summary

    var hasSelection: Bool { !selection.isEmptySelection }

    var selectionSummary: String {
        let apps = selection.applicationTokens.count
        let categories = selection.categoryTokens.count
        let sites = selection.webDomainTokens.count
        var parts: [String] = []
        if apps > 0 { parts.append("\(apps) app\(apps == 1 ? "" : "s")") }
        if categories > 0 { parts.append("\(categories) categor\(categories == 1 ? "y" : "ies")") }
        if sites > 0 { parts.append("\(sites) site\(sites == 1 ? "" : "s")") }
        return parts.isEmpty ? "Nothing selected" : parts.joined(separator: " · ")
    }

    // MARK: - Blocker

    /// Arms the daily blocker: schedules usage milestones (for widget estimates) and a
    /// limit event that the monitor extension turns into shields.
    func enableBlocker(isPremium: Bool) throws {
        guard isPremium else { throw ScreenTimeError.premiumRequired }
        guard isAuthorized || isDemoMode else { throw ScreenTimeError.notAuthorized }
        guard hasSelection else { throw ScreenTimeError.emptySelection }

        if isAuthorized {
            try startMonitoring()
        }
        isBlockerEnabled = true
        SharedStore.isBlockerEnabled = true
        SharedStore.blockerOffAt = nil
        blockerOffAt = nil
        lastError = nil
        WidgetCenter.shared.reloadAllTimelines()
    }

    private static let disarmNotificationID = "blocker.disarm"

    /// The blocker is armed and really blocking. Without Screen Time access (Preview Mode)
    /// nothing is blocked, so there is no cooldown and no stricter-only rule.
    var isEnforcing: Bool { isBlockerEnabled && isAuthorized }

    /// Instant disarm, only for when nothing is really blocked (see `isEnforcing`).
    func disarmWithoutCooldown() {
        guard !isEnforcing else { return requestDisarm() }
        BlockerDisarm.disarmNow()
        isBlockerEnabled = false
        blockerOffAt = nil
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Starts the 12-hour disarm countdown. The blocker stays fully armed until it ends.
    func requestDisarm() {
        let offAt = Date.now.addingTimeInterval(BlockerDisarm.cooldown)
        SharedStore.blockerOffAt = offAt
        blockerOffAt = offAt
        if isAuthorized { CooldownWake.schedule(.blockerDisarm, at: offAt) }
        scheduleCooldownNotice(
            id: Self.disarmNotificationID,
            body: "The blocker is off now. You waited 12 hours for this. Worth it?"
        )
    }

    func cancelDisarm() {
        SharedStore.blockerOffAt = nil
        blockerOffAt = nil
        CooldownWake.cancel(.blockerDisarm)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.disarmNotificationID])
    }

    /// While armed, changes may only make the blocker stricter. Loosening it goes through
    /// the 12-hour disarm.
    func allowsLimitChange(to minutes: Int) -> Bool {
        !isEnforcing || minutes <= dailyLimitMinutes
    }

    func allowsSelectionChange(to newSelection: FamilyActivitySelection) -> Bool {
        !isEnforcing || newSelection.covers(selection)
    }

    /// Tells the user when a 12-hour cooldown ends. Silently does nothing if notifications
    /// aren't allowed.
    private func scheduleCooldownNotice(id: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = "12 hours are up"
        content.body = body
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: BlockerDisarm.cooldown, repeats: false)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    // MARK: - Auto-tracking (widgets)

    /// Starts counting total screen time for the widgets and Shame Card, in 15-minute steps.
    /// Uses its own schedule, so it never blocks anything and survives the blocker being disarmed.
    func startAutoTracking() throws {
        guard isAuthorized else { throw ScreenTimeError.notAuthorized }
        guard !trackingSelection.isEmptySelection else { throw ScreenTimeError.emptySelection }

        let schedule = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59),
            repeats: true
        )
        var events: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
        for minutes in MilestonePlan.all {
            events[.milestone(minutes)] = makeEvent(thresholdMinutes: minutes, for: trackingSelection)
        }
        center.stopMonitoring([.tracking])
        do {
            try center.startMonitoring(.tracking, during: schedule, events: events)
        } catch {
            throw ScreenTimeError.monitoringFailed(Self.describe(error))
        }
        isAutoTracking = true
        SharedStore.isAutoTracking = true
        lastError = nil
        WidgetCenter.shared.reloadAllTimelines()
    }

    func stopAutoTracking() {
        center.stopMonitoring([.tracking])
        isAutoTracking = false
        SharedStore.isAutoTracking = false
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: - Adult-site filter

    private static let adultFilterNotificationID = "adultFilter.off"

    func enableAdultFilter(isPremium: Bool) throws {
        guard isPremium else { throw ScreenTimeError.premiumRequired }
        guard isAuthorized else { throw ScreenTimeError.notAuthorized }
        AdultFilter.apply()
        SharedStore.adultFilterEnabled = true
        SharedStore.adultFilterOffAt = nil
        CooldownWake.cancel(.adultFilterOff)
        isAdultFilterOn = true
        adultFilterOffAt = nil
        lastError = nil
    }

    /// Starts the 12-hour countdown. The filter stays on until it ends.
    func requestAdultFilterOff() {
        let offAt = Date.now.addingTimeInterval(AdultFilter.cooldown)
        SharedStore.adultFilterOffAt = offAt
        adultFilterOffAt = offAt
        if isAuthorized { CooldownWake.schedule(.adultFilterOff, at: offAt) }
        scheduleCooldownNotice(
            id: Self.adultFilterNotificationID,
            body: "The adult-site filter is off now. Changed your mind? Turn it back on in Doomroast."
        )
    }

    func cancelAdultFilterOff() {
        SharedStore.adultFilterOffAt = nil
        adultFilterOffAt = nil
        CooldownWake.cancel(.adultFilterOff)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.adultFilterNotificationID])
    }

    /// Used when the premium entitlement disappears (refund / revocation).
    nonisolated static func tearDownBlockingIfNeeded() {
        if SharedStore.adultFilterEnabled {
            AdultFilter.remove()
            SharedStore.adultFilterEnabled = false
            SharedStore.adultFilterOffAt = nil
            CooldownWake.cancel(.adultFilterOff)
        }
        guard SharedStore.isBlockerEnabled else { return }
        BlockerDisarm.disarmNow()
    }

    private func restartMonitoringSilently() {
        guard isAuthorized else { return }
        do {
            try startMonitoring()
        } catch {
            lastError = Self.describe(error)
        }
    }

    private func startMonitoring() throws {
        let schedule = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59),
            repeats: true
        )

        var events: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
        for minutes in MilestonePlan.all {
            events[.milestone(minutes)] = makeEvent(thresholdMinutes: minutes, for: selection)
        }
        events[.limitReached] = makeEvent(thresholdMinutes: dailyLimitMinutes, for: selection)

        center.stopMonitoring([.daily])
        // Restarting the schedule should not leave stale shields from an older, lower limit.
        if !SharedStore.limitHit() { ShieldController.clearShields() }

        do {
            try center.startMonitoring(.daily, during: schedule, events: events)
        } catch {
            throw ScreenTimeError.monitoringFailed(Self.describe(error))
        }

        // If today's usage already exceeds a newly lowered limit, block immediately.
        if SharedStore.trackedMinutes() >= dailyLimitMinutes {
            SharedStore.markLimitHit()
            ShieldController.applyShields(for: selection)
        } else if SharedStore.limitHit() {
            // Limit was raised above today's usage: lift the shields.
            ShieldController.clearShields()
            AppGroup.defaults.removeObject(forKey: SharedKeys.limitHitDay)
        }
    }

    private func makeEvent(thresholdMinutes: Int, for selection: FamilyActivitySelection) -> DeviceActivityEvent {
        let threshold = DateComponents(minute: thresholdMinutes)
        if #available(iOS 17.4, *) {
            return DeviceActivityEvent(
                applications: selection.applicationTokens,
                categories: selection.categoryTokens,
                webDomains: selection.webDomainTokens,
                threshold: threshold,
                includesPastActivity: true
            )
        }
        return DeviceActivityEvent(
            applications: selection.applicationTokens,
            categories: selection.categoryTokens,
            webDomains: selection.webDomainTokens,
            threshold: threshold
        )
    }

    private static func describe(_ error: Error) -> String {
        if let familyError = error as? FamilyControlsError {
            switch familyError {
            case .restricted: return "Screen Time is restricted on this device."
            case .unavailable: return "Screen Time isn't available here (Simulator or missing entitlement)."
            case .invalidAccountType: return "Sign in to iCloud to use Screen Time controls."
            case .invalidArgument: return "Invalid Screen Time request."
            case .authorizationConflict: return "Another app is managing Screen Time for this device."
            case .authorizationCanceled: return "You declined Screen Time access."
            case .networkError: return "Network error. Try again."
            case .authenticationMethodUnavailable: return "Set a device passcode to enable Screen Time controls."
            @unknown default: return familyError.localizedDescription
            }
        }
        return error.localizedDescription
    }
}
