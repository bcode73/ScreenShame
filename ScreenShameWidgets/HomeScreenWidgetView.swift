import SwiftUI
import WidgetKit

struct HomeScreenWidgetView: View {
    let entry: ShameEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if entry.isPremium {
                switch family {
                case .systemMedium: premiumMedium
                default: premiumSmall
                }
            } else {
                switch family {
                case .systemMedium: lockedMedium
                default: freeSmall
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(for: .widget) { Theme.black }
        .widgetURL(entry.isPremium ? AppLinks.dashboard : AppLinks.paywall)
    }

    // MARK: Premium

    private var premiumSmall: some View {
        VStack(alignment: .leading, spacing: 4) {
            header
            Spacer(minLength: 0)
            Text(entry.formattedTime)
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.alarm)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(entry.shortRoast)
                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                .foregroundStyle(Theme.bone)
                .lineLimit(2)
            meter
        }
    }

    private var premiumMedium: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                header
                Spacer(minLength: 0)
                Text(entry.formattedTime)
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.alarm)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text(entry.tier.label)
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundStyle(Theme.bone)
                meter
            }
            .frame(width: 130, alignment: .leading)

            Rectangle().fill(Theme.border).frame(width: 1)

            VStack(alignment: .leading, spacing: 6) {
                Text("“\(entry.roast)”")
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.bone)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                Text("— \(entry.persona.shortName) \(entry.persona.emoji)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(Theme.dim)
            }
        }
    }

    // MARK: Free

    /// The single basic static widget allowed on the free tier, with a visible watermark.
    private var freeSmall: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 18, weight: .heavy))
                .foregroundStyle(Theme.alarm)
            Text(ShameEntry.freeStaticRoast.uppercased())
                .font(.system(size: 14, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.bone)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            watermark
        }
    }

    private var lockedMedium: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "lock.fill")
                Text("LIVE SHAME LOCKED")
            }
            .font(.system(size: 12, weight: .heavy, design: .monospaced))
            .foregroundStyle(Theme.alarm)
            Text("Live screen time, persona roasts and no watermark come with Lifetime Shame.")
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundStyle(Theme.bone)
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
            Text("💀")
            Text(entry.isDemo ? "PREVIEW" : "WASTED TODAY")
                .font(.system(size: 9, weight: .heavy, design: .monospaced))
                .foregroundStyle(Theme.dim)
        }
        .font(.system(size: 10))
    }

    private var meter: some View {
        HStack(spacing: 3) {
            ForEach(UsageTier.allCases, id: \.rawValue) { level in
                Rectangle()
                    .fill(level <= entry.tier ? Theme.alarm : Theme.border)
                    .frame(height: 4)
            }
        }
        .padding(.top, 4)
    }

    private var watermark: some View {
        Text("ScreenShame")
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
    ShameEntry(date: .now, minutes: 438, persona: .toxicEx, isPremium: false, isDemo: false, isTracking: false)
}

#Preview("Medium", as: .systemMedium) {
    ShameHomeScreenWidget()
} timeline: {
    ShameEntry(date: .now, minutes: 438, persona: .disappointedMom, isPremium: true, isDemo: false, isTracking: true)
}
