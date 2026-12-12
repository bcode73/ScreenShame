import SwiftUI
import WidgetKit

struct LockScreenWidgetView: View {
    let entry: ShameEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                inline
            default:
                rectangular
            }
        }
        .containerBackground(for: .widget) { Color.clear }
        .widgetURL(entry.isPremium ? AppLinks.dashboard : AppLinks.paywall)
    }

    // "💀 7h 18m wasted"
    @ViewBuilder
    private var inline: some View {
        if !entry.isPremium {
            Text("🔒 ScreenShame · unlock live roasts")
        } else if entry.minutes == 0 {
            Text("💀 0m wasted… so far")
        } else {
            Text("💀 \(entry.formattedTime) wasted")
        }
    }

    // "7h 18m • GO OUTSIDE" + roast
    @ViewBuilder
    private var rectangular: some View {
        if !entry.isPremium {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Image(systemName: "lock.fill")
                    Text("SCREENSHAME")
                }
                .font(.system(size: 13, weight: .heavy, design: .monospaced))
                Text("Live roasts are part of Lifetime. Tap to unlock.")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: 1) {
                Text("\(entry.formattedTime) • \(entry.shortRoast)")
                    .font(.system(size: 15, weight: .heavy, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .widgetAccentable()
                Text(entry.roast)
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview("Rectangular", as: .accessoryRectangular) {
    ShameLockScreenWidget()
} timeline: {
    ShameEntry.placeholder
    ShameEntry(date: .now, minutes: 95, persona: .genZ, isPremium: true, isDemo: true, isTracking: true)
}

#Preview("Inline", as: .accessoryInline) {
    ShameLockScreenWidget()
} timeline: {
    ShameEntry.placeholder
}
