import SwiftUI

/// Real-data version of the onboarding reveal.
struct ShameRevealView: View {
    let summary: ActivitySummary

    var body: some View {
        ShameRevealContent(
            minutes: summary.totalMinutes,
            persona: summary.persona,
            topAppName: summary.topApps.first?.name,
            topAppMinutes: summary.topApps.first?.minutes ?? 0,
            pickups: summary.pickups,
            topAppBundleID: summary.topApps.first?.bundleID,
            topAppIsGame: summary.topApps.first?.isGame ?? false,
            longestMinutes: summary.longestMinutes,
            topSiteDomain: summary.topSiteDomain,
            topSiteMinutes: summary.topSiteMinutes,
            isDailyAverage: summary.isDailyAverage,
            daysAveraged: summary.daysAveraged,
            todayMinutes: summary.todayMinutes,
            guessMinutes: SharedStore.guessMinutes
        )
        // Pinned to the top so nothing gets cut off above the number.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}
