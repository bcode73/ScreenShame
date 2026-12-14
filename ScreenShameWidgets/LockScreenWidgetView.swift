import SwiftUI
import WidgetKit

struct LockScreenWidgetView: View {
    let entry: ShameEntry
    /// Set only by the screenshot host, which draws widgets outside WidgetKit.
    var familyOverride: WidgetFamily? = nil
    @Environment(\.widgetFamily) private var environmentFamily
    private var family: WidgetFamily { familyOverride ?? environmentFamily }

    var body: some View {
        Group {
            switch family {
            case .accessoryInline: inline
            case .accessoryCircular: circular
            default: rectangular
            }
        }
        .containerBackground(for: .widget) { Color.clear }
        .widgetURL(entry.isPremium ? AppLinks.dashboard : AppLinks.paywall)
    }

    // "💀 7h 18m wasted"
    @ViewBuilder
    private var inline: some View {
        if !entry.isPremium {
            Text("🔒 Doomroast · unlock live roasts")
        } else if entry.needsSetup {
            Text("💀 Doomroast · tap to set up")
        } else if entry.minutes == 0 {
            Text("💀 0m wasted… so far")
        } else {
            Text("💀 \(entry.formattedTime) wasted")
        }
    }

    // Ring filling toward the daily limit (or 8h), hours in the middle.
    @ViewBuilder
    private var circular: some View {
        if !entry.isPremium || entry.needsSetup {
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 1) {
                    if entry.isPremium {
                        Text("💀").font(.system(size: 16))
                    } else {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 16, weight: .heavy))
                    }
                    Text(entry.isPremium ? "SET UP" : "PRO")
                        .font(.system(size: 8, weight: .heavy, design: .monospaced))
                }
            }
            .widgetAccentable()
        } else {
            Gauge(value: Double(min(entry.minutes, entry.gaugeMax)), in: 0...Double(entry.gaugeMax)) {
                Text("💀")
            } currentValueLabel: {
                VStack(spacing: -2) {
                    Text("\(entry.minutes / 60)h")
                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                    Text("\(entry.minutes % 60)m")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                }
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .widgetAccentable()
        }
    }

    // "7h 18m • GO OUTSIDE" + roast
    @ViewBuilder
    private var rectangular: some View {
        if !entry.isPremium {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Image(systemName: "lock.fill")
                    Text("DOOMROAST")
                }
                .font(.system(size: 13, weight: .heavy, design: .monospaced))
                Text("Live roasts are part of Lifetime. Tap to unlock.")
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else if entry.needsSetup {
            VStack(alignment: .leading, spacing: 1) {
                Text("💀 DOOMROAST")
                    .font(.system(size: 13, weight: .heavy, design: .monospaced))
                    .widgetAccentable()
                Text("No number yet. Open the app and turn on auto-tracking.")
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: 1) {
                Text("\(entry.formattedTime) • \(entry.shortRoast)")
                    .font(.system(size: 15, weight: .heavy, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .widgetAccentable()
                // Proportional font and a length-capped roast so the line ends on a full sentence.
                Text(entry.widgetRoast)
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

#Preview("Rectangular", as: .accessoryRectangular) {
    ShameLockScreenWidget()
} timeline: {
    ShameEntry.placeholder
    ShameEntry(date: .now, minutes: 95, persona: .bestFriend, isPremium: true, isDemo: true, isTracking: true)
}

#Preview("Circular", as: .accessoryCircular) {
    ShameLockScreenWidget()
} timeline: {
    ShameEntry.placeholder
}

#Preview("Inline", as: .accessoryInline) {
    ShameLockScreenWidget()
} timeline: {
    ShameEntry.placeholder
}
