import SwiftUI
import WidgetKit

// The #Preview blocks in ScreenShameWidgets name the widgets, which are declared next to the
// widget extension's @main bundle. That file can't be compiled into this app (it would be a
// second @main), so these stand in for them.

struct ShameHomeScreenWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ShotsHomeScreen", provider: ShameProvider()) { entry in
            HomeScreenWidgetView(entry: entry)
        }
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct ShameLockScreenWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ShotsLockScreen", provider: ShameProvider()) { entry in
            LockScreenWidgetView(entry: entry)
        }
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}
