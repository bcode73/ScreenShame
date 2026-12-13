import SwiftUI
import WidgetKit

/// One widget snapshot, built entirely from App Group state.
struct ShameEntry: TimelineEntry {
    let date: Date
    let minutes: Int
    let persona: Persona
    let isPremium: Bool
    let isDemo: Bool
    /// The blocker is armed.
    let isTracking: Bool
    /// Auto-tracking counts total screen time for the widgets.
    var isAutoTracking: Bool = false
    var limitMinutes: Int = 60
    /// Bumped by the shuffle button.
    var variant: Int = 0

    var formattedTime: String { ShameTime.format(minutes) }
    var tier: UsageTier { UsageTier(minutes: minutes) }
    var roast: String { RoastEngine.roast(minutes: minutes, persona: persona, date: date, variant: variant) }
    var shortRoast: String { RoastEngine.shortRoast(minutes: minutes, persona: persona, date: date) }
    /// Length-capped roast for the Lock Screen, where long lines get cut off.
    var widgetRoast: String { RoastEngine.widgetRoast(minutes: minutes, persona: persona, date: date, variant: variant) }
    var daysPerYear: Int { ShameTime.daysPerYear(minutesPerDay: minutes) }
    /// Share of a 16-hour waking day.
    var wakingPercent: Int { Int((Double(minutes) / 960 * 100).rounded()) }

    /// Red alert: 6h or more, or past the blocker's limit. The widget turns red.
    var isAlarm: Bool { minutes > 0 && (tier == .doomed || (isTracking && minutes >= limitMinutes)) }

    /// Nothing feeds the number yet: no auto-tracking, no blocker, nothing confessed.
    var needsSetup: Bool { !isDemo && minutes == 0 && !isAutoTracking && !isTracking }

    /// Scale for the circular gauge: the daily limit when the blocker is armed, otherwise 8 hours.
    var gaugeMax: Int { isTracking ? max(limitMinutes, 15) : 480 }

    /// Static copy shown on the free tier's single basic widget.
    static let freeStaticRoast = "You're looking at a widget about your phone, on your phone."

    static let placeholder = ShameEntry(
        date: .now, minutes: 438, persona: .toxicEx,
        isPremium: true, isDemo: true, isTracking: true,
        isAutoTracking: true, limitMinutes: 120
    )

    static func current(at date: Date = .now) -> ShameEntry {
        ShameEntry(
            date: date,
            minutes: SharedStore.minutes(on: date),
            persona: SharedStore.effectivePersona,
            isPremium: SharedStore.isPremium,
            isDemo: SharedStore.isDemoMode,
            isTracking: SharedStore.isBlockerEnabled,
            isAutoTracking: SharedStore.isAutoTracking,
            limitMinutes: SharedStore.dailyLimitMinutes,
            variant: SharedStore.roastVariant
        )
    }
}

/// Shared provider for all Doomroast widgets.
/// The number only changes when the DeviceActivity monitor records a new milestone (it
/// reloads the widgets then) or the app is opened, so this timeline only adds an hourly
/// safety refresh and a midnight entry. Refreshing every 15 minutes on top of the monitor
/// used up iOS's daily refresh budget and left widgets frozen on an old number.
struct ShameProvider: TimelineProvider {
    func placeholder(in context: Context) -> ShameEntry { .placeholder }

    func getSnapshot(in context: Context, completion: @escaping (ShameEntry) -> Void) {
        if context.isPreview, SharedStore.minutes() == 0 {
            completion(.placeholder)
        } else {
            completion(.current())
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ShameEntry>) -> Void) {
        let now = Date.now
        let calendar = Calendar.current
        var entries: [ShameEntry] = [.current(at: now)]

        // Entry at midnight so the counter resets even if nothing triggers a reload.
        if let midnight = calendar.nextDate(after: now, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime),
           midnight.timeIntervalSince(now) < 60 * 60 * 2 {
            entries.append(.current(at: midnight))
        }

        let refresh = calendar.date(byAdding: .hour, value: 1, to: now) ?? now.addingTimeInterval(3600)
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }
}
