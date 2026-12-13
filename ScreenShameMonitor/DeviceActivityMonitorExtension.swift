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
        if activity == .blockerDisarm || activity == .adultFilterOff {
            // A 12-hour cooldown just ended. The wake can come a moment early, hence the slack.
            finishCooldowns(now: .now.addingTimeInterval(CooldownWake.slack))
            return
        }
        if activity == .tracking {
            // New day: the total resets by day key; just redraw the widgets.
            WidgetCenter.shared.reloadAllTimelines()
            return
        }
        guard activity == .daily else { return }

        // Finish cooldowns whose 12 hours ran out while the app was closed.
        if finishCooldowns() { return }

        // New day: lift yesterday's shields and reset the estimate.
        // (Also fires when monitoring is (re)started mid-day: keep shields if today's limit was hit.)
        if !SharedStore.limitHit() {
            ShieldController.clearShields()
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        if activity == .blockerDisarm || activity == .adultFilterOff {
            // Second chance, 30 minutes after the wake.
            finishCooldowns()
            return
        }
        guard activity == .daily else { return }
        // The repeating schedule ends at 23:59 — free the user until the next interval starts.
        ShieldController.clearShields()
        WidgetCenter.shared.reloadAllTimelines()
    }

    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        let shownBefore = SharedStore.minutes()
        if activity == .tracking {
            if let minutes = event.milestoneMinutes, isPlausible(minutes) {
                SharedStore.recordTotalMinutes(minutes)
                reloadWidgets(ifChangedFrom: shownBefore)
            }
            return
        }
        guard activity == .daily else { return }
        if finishCooldowns() { return }

        let alarmBefore = SharedStore.limitHit()
        if event == .limitReached {
            guard isPlausible(SharedStore.dailyLimitMinutes) else { return }
            SharedStore.recordTrackedMinutes(SharedStore.dailyLimitMinutes)
            raiseShieldsIfArmed()
        } else if let minutes = event.milestoneMinutes, isPlausible(minutes) {
            SharedStore.recordTrackedMinutes(minutes)
            // Safety net: if the limit event was missed, any milestone past the limit raises shields.
            if minutes >= SharedStore.dailyLimitMinutes {
                raiseShieldsIfArmed()
            }
        }

        if SharedStore.limitHit() != alarmBefore {
            WidgetCenter.shared.reloadAllTimelines()
        } else {
            reloadWidgets(ifChangedFrom: shownBefore)
        }
    }

    /// iOS gives widgets a limited number of refreshes a day. With the blocker and
    /// auto-tracking both on, milestones arrive twice, so only spend a refresh when the
    /// number the widgets show has actually moved. Otherwise the budget runs out by the
    /// afternoon and the widgets freeze on an old number.
    private func reloadWidgets(ifChangedFrom shownBefore: Int) {
        guard SharedStore.minutes() != shownBefore else { return }
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// iOS sometimes fires threshold events too early (for example right after monitoring
    /// starts). Usage can't be longer than the time since midnight, so those are ignored.
    private func isPlausible(_ minutes: Int) -> Bool {
        minutes <= SharedStore.minutesElapsedToday() + 1
    }

    /// Finishes a disarm or adult-filter switch-off whose cooldown is over.
    /// Returns `true` if the blocker was disarmed (the daily schedule is gone).
    @discardableResult
    private func finishCooldowns(now: Date = .now) -> Bool {
        let filterOff = AdultFilter.finishTurnOffIfDue(now: now)
        let disarmed = BlockerDisarm.finishIfDue(now: now)
        if filterOff || disarmed { WidgetCenter.shared.reloadAllTimelines() }
        return disarmed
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
