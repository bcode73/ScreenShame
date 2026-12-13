import SwiftUI
import WidgetKit

@main
struct ScreenShameWidgetsBundle: WidgetBundle {
    var body: some Widget {
        ShameLockScreenWidget()
        ShameHomeScreenWidget()
    }
}

// MARK: - Lock Screen (accessoryRectangular + accessoryCircular + accessoryInline)

struct ShameLockScreenWidget: Widget {
    let kind = "ScreenShameLockScreen"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ShameProvider()) { entry in
            LockScreenWidgetView(entry: entry)
        }
        .configurationDisplayName("Roast")
        .description("Today's wasted time and a roast on your Lock Screen. The ring fills up toward your limit.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

// MARK: - Home Screen (systemSmall + systemMedium + systemLarge)

struct ShameHomeScreenWidget: Widget {
    let kind = "ScreenShameHomeScreen"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ShameProvider()) { entry in
            HomeScreenWidgetView(entry: entry)
        }
        .configurationDisplayName("Shame Card")
        .description("How much of your day you burned. Turns red when it gets bad. Tap shuffle for a new roast.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}
