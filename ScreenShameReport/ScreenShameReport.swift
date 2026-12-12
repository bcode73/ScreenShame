import DeviceActivity
import SwiftUI

/// Device Activity Report extension. This is the ONLY place real Screen Time data can be read;
/// the system renders these views inside the app's `DeviceActivityReport` and keeps the data sandboxed.
@main
struct ScreenShameReport: DeviceActivityReportExtension {
    var body: some DeviceActivityReportScene {
        TotalActivityReport { summary in
            TotalActivityView(summary: summary)
        }
        ShameRevealReport { summary in
            ShameRevealView(summary: summary)
        }
    }
}
