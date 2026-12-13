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
            isDailyAverage: summary.isDailyAverage,
            daysAveraged: summary.daysAveraged,
            todayMinutes: summary.todayMinutes,
            guessMinutes: SharedStore.guessMinutes
        )
    }
}
