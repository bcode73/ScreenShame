import Foundation
import Observation
import UIKit
import UserNotifications

/// Opt-in nightly roast: a local notification at 9pm that brings people back to the
/// dashboard, where the real Screen Time report lives. Nothing leaves the phone.
///
/// Repeating notifications can't change their text, so we schedule the next 7 nights one
/// by one (each with a different line) and top the queue up every time the app opens.
@MainActor
@Observable
final class NotificationManager {
    static let hour = 21
    private static let idPrefix = "nightly."
    private static let nightsAhead = 7

    private(set) var systemStatus: UNAuthorizationStatus = .notDetermined
    private(set) var isEnabled: Bool = SharedStore.nightlyRoastsEnabled

    @ObservationIgnored private let center = UNUserNotificationCenter.current()

    /// Turned on by the user and allowed by iOS.
    var isActive: Bool {
        isEnabled && (systemStatus == .authorized || systemStatus == .provisional || systemStatus == .ephemeral)
    }

    /// The user said no in the system prompt (or turned us off in Settings).
    var isBlockedBySystem: Bool { systemStatus == .denied }

    func refresh() async {
        systemStatus = await center.notificationSettings().authorizationStatus
        isEnabled = SharedStore.nightlyRoastsEnabled
        if isActive {
            await scheduleUpcoming()
        }
    }

    /// Asks iOS for permission if needed, then schedules the next week of roasts.
    @discardableResult
    func enable() async -> Bool {
        if systemStatus == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
        }
        systemStatus = await center.notificationSettings().authorizationStatus
        guard systemStatus == .authorized || systemStatus == .provisional || systemStatus == .ephemeral else {
            return false
        }
        SharedStore.nightlyRoastsEnabled = true
        isEnabled = true
        await scheduleUpcoming()
        return true
    }

    func disable() async {
        SharedStore.nightlyRoastsEnabled = false
        isEnabled = false
        await removeScheduled()
    }

    func openSystemSettings() {
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }

    // MARK: Scheduling

    private func scheduleUpcoming() async {
        await removeScheduled()

        let persona = SharedStore.effectivePersona
        let calendar = Calendar.current
        let now = Date.now
        var added = 0
        var dayOffset = 0

        while added < Self.nightsAhead, dayOffset <= Self.nightsAhead {
            defer { dayOffset += 1 }
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: now),
                  let fireDate = calendar.date(bySettingHour: Self.hour, minute: 0, second: 0, of: day),
                  fireDate > now
            else { continue }

            let content = UNMutableNotificationContent()
            content.title = "\(persona.emoji) \(persona.shortName)"
            content.body = RoastEngine.nightlyNudge(persona: persona, date: fireDate)
            content.sound = .default

            let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
            let request = UNNotificationRequest(
                identifier: Self.idPrefix + SharedStore.dayKey(for: fireDate),
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            )
            try? await center.add(request)
            added += 1
        }
    }

    private func removeScheduled() async {
        let ids = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(Self.idPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }
}
