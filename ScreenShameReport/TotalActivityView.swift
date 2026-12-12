import FamilyControls
import ManagedSettings
import SwiftUI

/// Rendered by the system inside the app's Live Usage card.
struct TotalActivityView: View {
    let summary: ActivitySummary

    private var tier: UsageTier { UsageTier(minutes: summary.totalMinutes) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(ShameTime.format(summary.totalMinutes))
                .font(Theme.display(64))
                .foregroundStyle(Theme.alarm)
                .monospacedDigit()

            HStack {
                Text(tier.label)
                    .font(Theme.mono(11, .heavy))
                    .foregroundStyle(Theme.bone)
                Spacer()
                Text("\(summary.pickups) PICKUPS")
                    .font(Theme.mono(11, .bold))
                    .foregroundStyle(Theme.dim)
            }

            HStack(spacing: 4) {
                ForEach(UsageTier.allCases, id: \.rawValue) { level in
                    Rectangle()
                        .fill(level <= tier ? Theme.alarm : Theme.border)
                        .frame(height: 6)
                }
            }

            Text("“\(RoastEngine.roast(minutes: summary.totalMinutes, persona: summary.persona))”")
                .font(Theme.mono(15, .semibold))
                .foregroundStyle(Theme.bone)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 4)

            Text("// TOP OFFENDERS")
                .font(Theme.mono(11, .bold))
                .tracking(1.5)
                .foregroundStyle(Theme.dim)

            if summary.topApps.isEmpty {
                Text("No app usage recorded yet today. Suspicious.")
                    .font(Theme.mono(12, .medium))
                    .foregroundStyle(Theme.dim)
            } else {
                let maxMinutes = max(summary.topApps.first?.minutes ?? 1, 1)
                VStack(spacing: 10) {
                    ForEach(Array(summary.topApps.enumerated()), id: \.element.id) { index, app in
                        row(rank: index + 1, app: app, maxMinutes: maxMinutes)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
        .background(Theme.surface)
    }

    private func row(rank: Int, app: ActivitySummary.AppUsage, maxMinutes: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text(String(format: "%02d", rank))
                    .font(Theme.mono(11, .heavy))
                    .foregroundStyle(Theme.alarm)
                if let token = app.token {
                    Label(token)
                        .labelStyle(.iconOnly)
                        .frame(width: 18, height: 18)
                }
                Text(app.name.uppercased())
                    .font(Theme.mono(13, .bold))
                    .foregroundStyle(Theme.bone)
                    .lineLimit(1)
                Spacer()
                Text(ShameTime.format(app.minutes))
                    .font(Theme.mono(13, .heavy))
                    .foregroundStyle(Theme.bone)
            }
            GeometryReader { proxy in
                Rectangle()
                    .fill(rank == 1 ? Theme.alarm : Theme.bone.opacity(0.4))
                    .frame(width: proxy.size.width * CGFloat(app.minutes) / CGFloat(maxMinutes))
            }
            .frame(height: 3)
        }
    }
}
