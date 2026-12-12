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
            persona: SharedStore.effectivePersona
        )
    }
}
