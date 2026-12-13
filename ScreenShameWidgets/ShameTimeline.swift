import SwiftUI
import WidgetKit

/// One widget snapshot, built entirely from App Group state.
struct ShameEntry: TimelineEntry {
    let date: Date
    let minutes: Int
    let persona: Persona
    let isPremium: Bool
    let isDemo: Bool
    let isTracking: Bool

    var formattedTime: String { ShameTime.format(minutes) }
    var tier: UsageTier { UsageTier(minutes: minutes) }
    var roast: String { RoastEngine.roast(minutes: minutes, persona: persona, date: date) }
    var shortRoast: String { RoastEngine.shortRoast(minutes: minutes, persona: persona, date: date) }
    /// Length-capped roast for the Lock Screen, where long lines get cut off.
    var widgetRoast: String { RoastEngine.widgetRoast(minutes: minutes, persona: persona, date: date) }

    /// Static copy shown on the free tier's single basic widget.
    static let freeStaticRoast = "Your phone is stealing your life. Put it down."

    static let placeholder = ShameEntry(
        date: .now, minutes: 438, persona: .africanDad,
        isPremium: true, isDemo: true, isTracking: true
    )

    static func current(at date: Date = .now) -> ShameEntry {
        ShameEntry(
            date: date,
            minutes: SharedStore.minutes(on: date),
            persona: SharedStore.effectivePersona,
            isPremium: SharedStore.isPremium,
            isDemo: SharedStore.isDemoMode,
            isTracking: SharedStore.isBlockerEnabled
        )
    }
}

/// Shared provider for all ScreenShame widgets.
/// The DeviceActivity monitor calls `WidgetCenter.reloadAllTimelines()` every 15 minutes
/// of tracked usage; this timeline also refreshes every 15 minutes and at midnight.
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

        let refresh = calendar.date(byAdding: .minute, value: 15, to: now) ?? now.addingTimeInterval(900)
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }
}
