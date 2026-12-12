import SwiftUI
import WidgetKit

@main
struct ScreenShameWidgetsBundle: WidgetBundle {
    var body: some Widget {
        ShameLockScreenWidget()
        ShameHomeScreenWidget()
    }
}

// MARK: - Lock Screen (accessoryRectangular + accessoryInline)

struct ShameLockScreenWidget: Widget {
    let kind = "ScreenShameLockScreen"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ShameProvider()) { entry in
            LockScreenWidgetView(entry: entry)
        }
        .configurationDisplayName("Roast")
        .description("Today's wasted time + a one-line roast, right on your Lock Screen.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline])
    }
}

// MARK: - Home Screen (systemSmall + systemMedium)

struct ShameHomeScreenWidget: Widget {
    let kind = "ScreenShameHomeScreen"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ShameProvider()) { entry in
            HomeScreenWidgetView(entry: entry)
        }
        .configurationDisplayName("Shame Card")
        .description("A brutal red-on-black reminder of how much time you've burned.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}
