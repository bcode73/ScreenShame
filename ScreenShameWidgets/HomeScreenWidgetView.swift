import AppIntents
import SwiftUI
import WidgetKit

/// Home Screen widgets. Black with a red number normally; the whole widget turns red
/// (black text) at 6h+ or once the blocker's limit is gone, so it's impossible to ignore.
struct HomeScreenWidgetView: View {
    let entry: ShameEntry
    /// Set only by the screenshot host, which draws widgets outside WidgetKit.
    var familyOverride: WidgetFamily? = nil
    @Environment(\.widgetFamily) private var environmentFamily
    private var family: WidgetFamily { familyOverride ?? environmentFamily }

    var body: some View {
        content
            .padding(family == .systemLarge ? 18 : 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .containerBackground(for: .widget) { background }
            .widgetURL(entry.isPremium ? AppLinks.dashboard : AppLinks.paywall)
    }

    @ViewBuilder
    private var content: some View {
        if !entry.isPremium {
            switch family {
            case .systemSmall: freeSmall
            default: lockedWide
            }
        } else if entry.needsSetup {
            setup
        } else {
            switch family {
            case .systemMedium: medium
            case .systemLarge: large
            default: small
            }
        }
    }

    // MARK: Palette (flips when the widget is in alarm)

    private var alarm: Bool { entry.isPremium && entry.isAlarm }
    private var background: Color { alarm ? Theme.alarm : Theme.black }
    private var ink: Color { alarm ? Theme.black : Theme.bone }
    private var number: Color { alarm ? Theme.black : Theme.alarm }
    private var muted: Color { ink.opacity(0.6) }
    private var line: Color { alarm ? Theme.black.opacity(0.35) : Theme.border }

    // MARK: Small

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Spacer(minLength: 0)
            bigNumber(size: 42)
            Text(entry.shortRoast)
                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                .foregroundStyle(ink)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            meter(height: 5).padding(.top, 7)
            Text("= \(entry.daysPerYear) DAYS A YEAR")
                .font(.system(size: 9, weight: .heavy, design: .monospaced))
                .foregroundStyle(muted)
                .padding(.top, 5)
        }
    }

    // MARK: Medium

    private var medium: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 0) {
                header
                Spacer(minLength: 0)
                bigNumber(size: 44)
                Text(entry.tier.label)
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundStyle(ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                meter(height: 5).padding(.top, 7)
                Text("= \(entry.daysPerYear) DAYS A YEAR")
                    .font(.system(size: 9, weight: .heavy, design: .monospaced))
                    .foregroundStyle(muted)
                    .padding(.top, 5)
            }
            .frame(width: 132, alignment: .leading)

            Rectangle().fill(line).frame(width: 1)

            VStack(alignment: .leading, spacing: 0) {
                Text("“\(entry.roast)”")
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(ink)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 6)
                HStack(alignment: .center) {
                    personaTag
                    Spacer(minLength: 4)
                    shuffleButton
                }
            }
        }
    }

    // MARK: Large ("Shame Poster")

    private var large: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(entry.isDemo ? "PREVIEW · SAMPLE DATA" : "DAILY SHAME REPORT")
                    .font(.system(size: 11, weight: .heavy, design: .monospaced))
                    .tracking(2)
                    .foregroundStyle(ink)
                Spacer()
                Text(entry.date, format: .dateTime.month(.abbreviated).day())
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .textCase(.uppercase)
                    .foregroundStyle(muted)
            }
            Rectangle().fill(ink).frame(height: 2).padding(.top, 8)

            Spacer(minLength: 6)

            Text("I WASTED")
                .font(.system(size: 13, weight: .heavy, design: .monospaced))
                .tracking(3)
                .foregroundStyle(ink)
            bigNumber(size: 78)
            Text("ON MY PHONE TODAY")
                .font(.system(size: 13, weight: .heavy, design: .monospaced))
                .tracking(3)
                .foregroundStyle(ink)
            meter(height: 7).padding(.top, 12)
            Text("STATUS: \(entry.tier.label)")
                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                .foregroundStyle(alarm ? Theme.black : Theme.alarm)
                .padding(.top, 6)

            Spacer(minLength: 8)

            VStack(alignment: .leading, spacing: 10) {
                Text("“\(entry.roast)”")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundStyle(ink)
                    .minimumScaleFactor(0.6)
                HStack {
                    personaTag
                    Spacer()
                    shuffleButton
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(Rectangle().strokeBorder(line, lineWidth: 1))

            Text("= \(entry.daysPerYear) DAYS A YEAR · \(entry.wakingPercent)% OF YOUR WAKING DAY")
                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.top, 10)
        }
    }

    // MARK: Setup (Lifetime, but nothing is counting yet)

    private var setup: some View {
        VStack(alignment: .leading, spacing: 6) {
            header
            Spacer(minLength: 0)
            Text("No number yet.")
                .font(.system(size: family == .systemSmall ? 20 : 24, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.bone)
            Text("Open Doomroast and tap “Auto-track for widgets”.")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(Theme.bone.opacity(0.7))
                .lineLimit(3)
                .minimumScaleFactor(0.8)
            Text("TAP TO SET UP →")
                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                .foregroundStyle(Theme.alarm)
                .padding(.top, 4)
        }
    }

    // MARK: Free

    /// The single basic widget on the free tier: a locked teaser, watermarked.
    private var freeSmall: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: "lock.fill")
                Text("TODAY")
            }
            .font(.system(size: 9, weight: .heavy, design: .monospaced))
            .foregroundStyle(Theme.bone.opacity(0.6))
            Spacer(minLength: 0)
            Text("?h ??m")
                .font(.system(size: 40, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.alarm)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(ShameEntry.freeStaticRoast.uppercased())
                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                .foregroundStyle(Theme.bone)
                .lineLimit(3)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            watermark
        }
    }

    private var lockedWide: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "lock.fill")
                Text("LIVE SHAME LOCKED")
            }
            .font(.system(size: 12, weight: .heavy, design: .monospaced))
            .foregroundStyle(Theme.alarm)
            Text("?h ??m")
                .font(.system(size: family == .systemLarge ? 72 : 40, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.alarm)
            Text("Your real screen time, a fresh roast every 15 minutes, and a widget that turns red when it gets bad. Comes with Lifetime.")
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundStyle(Theme.bone)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            HStack {
                watermark
                Spacer()
                Text("TAP TO UNLOCK →")
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundStyle(Theme.alarm)
            }
        }
    }

    // MARK: Pieces

    private var header: some View {
        HStack(spacing: 4) {
            Text(alarm ? "🚨" : "💀")
            Text(entry.isDemo ? "PREVIEW" : (alarm ? "RED ALERT" : "WASTED TODAY"))
                .font(.system(size: 9, weight: .heavy, design: .monospaced))
                .foregroundStyle(muted)
        }
        .font(.system(size: 10))
    }

    private func bigNumber(size: CGFloat) -> some View {
        Text(entry.formattedTime)
            .font(.system(size: size, weight: .heavy, design: .rounded))
            .foregroundStyle(number)
            .minimumScaleFactor(0.5)
            .lineLimit(1)
            .contentTransition(.numericText())
            .widgetAccentable()
    }

    private func meter(height: CGFloat) -> some View {
        HStack(spacing: 3) {
            ForEach(UsageTier.allCases, id: \.rawValue) { level in
                Rectangle()
                    .fill(level <= entry.tier ? (alarm ? Theme.black : Theme.alarm) : line)
                    .frame(height: height)
            }
        }
    }

    private var personaTag: some View {
        Text("\(entry.persona.emoji) \(entry.persona.shortName)")
            .font(.system(size: 10, weight: .bold, design: .monospaced))
            .foregroundStyle(muted)
            .lineLimit(1)
    }

    /// Interactive (iOS 17): a new roast without opening the app.
    private var shuffleButton: some View {
        Button(intent: ShuffleRoastIntent()) {
            Image(systemName: "shuffle")
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(ink)
                .frame(width: 30, height: 24)
                .overlay(Rectangle().strokeBorder(ink.opacity(0.45), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("New roast")
    }

    private var watermark: some View {
        Text("Doomroast")
            .font(.system(size: 10, weight: .heavy, design: .monospaced))
            .foregroundStyle(Theme.bone.opacity(0.5))
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .overlay(Rectangle().strokeBorder(Theme.bone.opacity(0.35), lineWidth: 1))
    }
}

#Preview("Small", as: .systemSmall) {
    ShameHomeScreenWidget()
} timeline: {
    ShameEntry.placeholder
    ShameEntry(date: .now, minutes: 150, persona: .bestFriend, isPremium: true, isDemo: false, isTracking: false, isAutoTracking: true)
    ShameEntry(date: .now, minutes: 438, persona: .realist, isPremium: false, isDemo: false, isTracking: false)
}

#Preview("Medium", as: .systemMedium) {
    ShameHomeScreenWidget()
} timeline: {
    ShameEntry(date: .now, minutes: 438, persona: .boss, isPremium: true, isDemo: false, isTracking: true, isAutoTracking: true)
    ShameEntry(date: .now, minutes: 200, persona: .genZ, isPremium: true, isDemo: false, isTracking: false, isAutoTracking: true)
}

#Preview("Large", as: .systemLarge) {
    ShameHomeScreenWidget()
} timeline: {
    ShameEntry(date: .now, minutes: 402, persona: .futureYou, isPremium: true, isDemo: false, isTracking: false, isAutoTracking: true)
}
