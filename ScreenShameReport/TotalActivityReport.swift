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

    static let empty = ActivitySummary(totalMinutes: 0, pickups: 0, topApps: [], persona: .freeDefault)
}

struct TotalActivityReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .totalActivity
    let content: (ActivitySummary) -> TotalActivityView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> ActivitySummary {
        await ActivityAggregator.summarize(data)
    }
}

/// Onboarding reveal scene (shown before the paywall).
struct ShameRevealReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .shameReveal
    let content: (ActivitySummary) -> ShameRevealView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> ActivitySummary {
        await ActivityAggregator.summarize(data)
    }
}

enum ActivityAggregator {
    /// During onboarding the user hasn't hit the paywall yet, so roast them with the persona
    /// they just picked (a taste of Lifetime). Afterwards, honor the free-tier lock.
    static var persona: Persona {
        SharedStore.hasOnboarded ? SharedStore.effectivePersona : SharedStore.persona
    }

    static func summarize(_ data: DeviceActivityResults<DeviceActivityData>) async -> ActivitySummary {
        var total: TimeInterval = 0
        var pickups = 0
        var perApp: [String: (name: String, token: ApplicationToken?, seconds: TimeInterval)] = [:]

        for await device in data {
            for await segment in device.activitySegments {
                total += segment.totalActivityDuration
                for await category in segment.categories {
                    for await app in category.applications {
                        let name = app.application.localizedDisplayName
                            ?? app.application.bundleIdentifier
                            ?? "Unknown app"
                        let key = app.application.bundleIdentifier ?? name
                        let existing = perApp[key]?.seconds ?? 0
                        perApp[key] = (name, app.application.token, existing + app.totalActivityDuration)
                        pickups += app.numberOfPickups
                    }
                }
            }
        }

        let topApps = perApp
            .map { key, value in
                ActivitySummary.AppUsage(id: key, name: value.name, token: value.token, minutes: Int(value.seconds / 60))
            }
            .filter { $0.minutes > 0 }
            .sorted { $0.minutes > $1.minutes }
            .prefix(5)

        return ActivitySummary(
            totalMinutes: Int(total / 60),
            pickups: pickups,
            topApps: Array(topApps),
            persona: persona
        )
    }
}
