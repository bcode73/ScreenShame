import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings
import UserNotifications
import WidgetKit

/// Runs in the background (tight ~6 MB memory budget) whenever the daily schedule
/// starts/ends or a usage threshold is crossed.
final class DeviceActivityMonitorExtension: DeviceActivityMonitor {

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        if activity == .tracking {
            // New day: the total resets by day key; just redraw the widgets.
            WidgetCenter.shared.reloadAllTimelines()
            return
        }
        guard activity == .daily else { return }

        // New day: lift yesterday's shields and reset the estimate.
        // (Also fires when monitoring is (re)started mid-day: keep shields if today's limit was hit.)
        if !SharedStore.limitHit() {
            ShieldController.clearShields()
        }
        // Finish an adult-filter switch-off whose 12 hours ran out while the app was closed.
        AdultFilter.finishTurnOffIfDue()
        WidgetCenter.shared.reloadAllTimelines()
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        guard activity == .daily else { return }
        // The repeating schedule ends at 23:59 — free the user until the next interval starts.
        ShieldController.clearShields()
        WidgetCenter.shared.reloadAllTimelines()
    }

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        if activity == .tracking {
            if let minutes = event.milestoneMinutes {
                SharedStore.recordTotalMinutes(minutes)
                WidgetCenter.shared.reloadAllTimelines()
            }
            return
        }
        guard activity == .daily else { return }

        if event == .limitReached {
            SharedStore.recordTrackedMinutes(SharedStore.dailyLimitMinutes)
            raiseShieldsIfArmed()
        } else if let minutes = event.milestoneMinutes {
            SharedStore.recordTrackedMinutes(minutes)
            // Safety net: if the limit event was missed, any milestone past the limit raises shields.
            if minutes >= SharedStore.dailyLimitMinutes {
                raiseShieldsIfArmed()
            }
        }

        WidgetCenter.shared.reloadAllTimelines()
    }

    private func raiseShieldsIfArmed() {
        let firstTimeToday = !SharedStore.limitHit()
        SharedStore.markLimitHit()
        guard SharedStore.isPremium, SharedStore.isBlockerEnabled else { return }
        ShieldController.applyShields(for: SelectionStore.load())
        if firstTimeToday { notifyShieldsUp() }
    }

    /// One heads-up per day when the shield drops. Silently does nothing if the user
    /// never allowed notifications.
    private func notifyShieldsUp() {
        let persona = SharedStore.effectivePersona
        let content = UNMutableNotificationContent()
        content.title = RoastEngine.shieldTitle(persona: persona)
        content.body = RoastEngine.limitHitNotice(persona: persona, limitMinutes: SharedStore.dailyLimitMinutes)
        content.sound = .default
        let request = UNNotificationRequest(identifier: "limit." + SharedStore.dayKey(), content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
