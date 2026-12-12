import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings
import WidgetKit

/// Runs in the background (tight ~6 MB memory budget) whenever the daily schedule
/// starts/ends or a usage threshold is crossed.
final class DeviceActivityMonitorExtension: DeviceActivityMonitor {

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        guard activity == .daily else { return }

        // New day: lift yesterday's shields and reset the estimate.
        // (Also fires when monitoring is (re)started mid-day: keep shields if today's limit was hit.)
        if !SharedStore.limitHit() {
            ShieldController.clearShields()
        }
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
        guard activity == .daily else { return }

        if event == .limitReached {
            SharedStore.recordTrackedMinutes(SharedStore.dailyLimitMinutes)
            SharedStore.markLimitHit()
            if SharedStore.isPremium && SharedStore.isBlockerEnabled {
                ShieldController.applyShields(for: SelectionStore.load())
            }
        } else if let minutes = event.milestoneMinutes {
            SharedStore.recordTrackedMinutes(minutes)
            // Safety net: if the limit event was missed, any milestone past the limit raises shields.
            if minutes >= SharedStore.dailyLimitMinutes,
               SharedStore.isPremium, SharedStore.isBlockerEnabled {
                SharedStore.markLimitHit()
                ShieldController.applyShields(for: SelectionStore.load())
            }
        }

        WidgetCenter.shared.reloadAllTimelines()
    }
}
