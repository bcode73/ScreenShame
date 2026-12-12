import DeviceActivity
import SwiftUI

// Compiled into: ScreenShame (app), ScreenShameReport.

extension DeviceActivityReport.Context {
    /// Today's total usage, top apps and a persona roast.
    static let totalActivity = Self("ScreenShame.TotalActivity")
}

extension DeviceActivityReport.Context {
    /// Onboarding "reveal": one giant number + roast, shown before the paywall.
    static let shameReveal = Self("ScreenShame.ShameReveal")
}
