import DeviceActivity
import ManagedSettings
import SwiftUI

/// Aggregated data handed to the report view.
struct ActivitySummary {
    struct AppUsage: Identifiable {
        let id: String
        let name: String
        let token: ApplicationToken?
        let minutes: Int
    }

    let totalMinutes: Int
    let pickups: Int
    let topApps: [AppUsage]
    let persona: Persona
    /// True when the numbers are a per-day average of earlier days, not today's running total.
    var isDailyAverage: Bool = false
    /// How many earlier days went into the average.
    var daysAveraged: Int = 0
    /// Today's running total, so the reveal can show it next to the average.
    var todayMinutes: Int = 0

    static let empty = ActivitySummary(totalMinutes: 0, pickups: 0, topApps: [], persona: .freeDefault)
}

struct TotalActivityReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .totalActivity
    let content: (ActivitySummary) -> TotalActivityView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> ActivitySummary {
        await ActivityAggregator.summarize(data, mode: .today)
    }
}

/// Onboarding reveal scene (shown before the paywall).
struct ShameRevealReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .shameReveal
    let content: (ActivitySummary) -> ShameRevealView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> ActivitySummary {
        await ActivityAggregator.summarize(data, mode: .dailyAverage)
    }
}

enum ActivityAggregator {
    enum Mode {
        /// Everything in the filter counts as today (dashboard card).
        case today
        /// Average the full days before today. Falls back to today when there's no history,
        /// so someone installing at 8am isn't roasted for 20 minutes.
        case dailyAverage
    }

    /// During onboarding the user hasn't hit the paywall yet, so roast them with the persona
    /// they just picked (a taste of Lifetime). Afterwards, honor the free-tier lock.
    static var persona: Persona {
        SharedStore.hasOnboarded ? SharedStore.effectivePersona : SharedStore.persona
    }

    private struct Bucket {
        var seconds: TimeInterval = 0
        var pickups = 0
        var apps: [String: (name: String, token: ApplicationToken?, seconds: TimeInterval)] = [:]
        /// Distinct days with any usage (an iPhone and an iPad on the same day count once).
        var days: Set<Date> = []
    }

    static func summarize(_ data: DeviceActivityResults<DeviceActivityData>, mode: Mode) async -> ActivitySummary {
        let startOfToday = Calendar.current.startOfDay(for: .now)
        var past = Bucket()
        var today = Bucket()

        for await device in data {
            for await segment in device.activitySegments {
                if mode == .dailyAverage, segment.dateInterval.end <= startOfToday {
                    await add(segment, to: &past)
                } else {
                    await add(segment, to: &today)
                }
            }
        }

        let todayMinutes = Int(today.seconds / 60)
        if mode == .dailyAverage, !past.days.isEmpty {
            return makeSummary(past, divisor: past.days.count, isAverage: true, todayMinutes: todayMinutes)
        }
        return makeSummary(today, divisor: 1, isAverage: false, todayMinutes: todayMinutes)
    }

    private static func add(_ segment: DeviceActivityData.ActivitySegment, to bucket: inout Bucket) async {
        bucket.seconds += segment.totalActivityDuration
        if segment.totalActivityDuration > 0 {
            bucket.days.insert(Calendar.current.startOfDay(for: segment.dateInterval.start))
        }
        for await category in segment.categories {
            for await app in category.applications {
                let name = app.application.localizedDisplayName
                    ?? app.application.bundleIdentifier
                    ?? "Unknown app"
                let key = app.application.bundleIdentifier ?? name
                let existing = bucket.apps[key]?.seconds ?? 0
                bucket.apps[key] = (name, app.application.token, existing + app.totalActivityDuration)
                bucket.pickups += app.numberOfPickups
            }
        }
    }

    private static func makeSummary(_ bucket: Bucket, divisor: Int, isAverage: Bool, todayMinutes: Int) -> ActivitySummary {
        let days = Double(max(divisor, 1))
        let topApps = bucket.apps
            .map { key, value in
                ActivitySummary.AppUsage(
                    id: key, name: value.name, token: value.token,
                    minutes: Int(value.seconds / days / 60)
                )
            }
            .filter { $0.minutes > 0 }
            .sorted { $0.minutes > $1.minutes }
            .prefix(5)

        return ActivitySummary(
            totalMinutes: Int(bucket.seconds / days / 60),
            pickups: Int((Double(bucket.pickups) / days).rounded()),
            topApps: Array(topApps),
            persona: persona,
            isDailyAverage: isAverage,
            daysAveraged: isAverage ? divisor : 0,
            todayMinutes: todayMinutes
        )
    }
}
