import DeviceActivity
import FamilyControls
import SwiftUI

/// The "Today" card: the sandboxed DeviceActivityReport (real data) or a mock in Preview Mode,
/// the number the widgets use, and the share button.
struct UsageCardView: View {
    let persona: Persona
    let estimatedMinutes: Int
    let isDemo: Bool
    let onConfess: () -> Void
    let onClearConfession: () -> Void
    let onShare: () -> Void

    @Environment(ScreenTimeManager.self) private var screenTime
    @State private var showTrackingPicker = false
    @State private var trackingError: String?
    @State private var showWhy = false

    /// Today, all devices of this user (individual authorization).
    private var todayFilter: DeviceActivityFilter {
        let interval = Calendar.current.dateInterval(of: .day, for: .now)
            ?? DateInterval(start: Calendar.current.startOfDay(for: .now), duration: 86_400)
        return DeviceActivityFilter(segment: .daily(during: interval), users: .all, devices: .init([.iPhone, .iPad]))
    }

    private var showsSampleTag: Bool {
        #if DEBUG
        return isDemo && !Self.hidesSampleTag
        #else
        return isDemo
        #endif
    }

    #if DEBUG
    /// Screenshot builds only (Screenshots/): the sample numbers stand in for a real day there.
    static var hidesSampleTag = false
    #endif

    var body: some View {
        @Bindable var screenTime = screenTime

        VStack(alignment: .leading, spacing: 16) {
            HStack {
                SectionLabel(text: "Today")
                Spacer()
                if showsSampleTag { BrutalTag(text: "Sample data") }
            }

            if isDemo {
                MockUsageReport(persona: persona)
            } else if screenTime.isAuthorized {
                // Fixed height: the report can't size itself. Tall enough for the number,
                // a 3-line roast and 4 apps.
                DeviceActivityReport(.totalActivity, filter: todayFilter)
                    .frame(height: 440)
                    .background(Theme.surface)
            } else {
                notAuthorized
            }

            if !isDemo && screenTime.isAuthorized {
                Hairline()
                widgetNumber
                autoTracking
            }

            if isDemo || screenTime.isAuthorized {
                Button(action: onShare) {
                    Label("Share today's damage", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.brutal)
            }
        }
        .brutalCard()
        .familyActivityPicker(
            headerText: "Tap “All Apps & Categories” at the top, then Done.",
            footerText: "This only feeds your widgets and Shame Card. Nothing here gets blocked.",
            isPresented: $showTrackingPicker,
            selection: $screenTime.trackingSelection
        )
        .onChange(of: showTrackingPicker) { _, isOpen in
            if !isOpen { applyTrackingSelection() }
        }
        .alert("Why a second number?", isPresented: $showWhy) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Apple keeps your exact Screen Time inside the report above, and no app can read it. Widgets and Shame Cards use auto-tracking, in 15-minute steps, or the total you confess, whichever is higher. A confession stays until midnight, or until you clear it.")
        }
    }

    private var widgetNumber: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 2) {
                    Text("WIDGETS SEE")
                        .font(Theme.mono(10, .bold))
                        .foregroundStyle(Theme.dim)
                    Button {
                        showWhy = true
                    } label: {
                        Image(systemName: "info.circle")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.dim)
                            .frame(width: 28, height: 22)
                    }
                    .buttonStyle(.hapticPlain)
                    .accessibilityLabel("Why widgets show their own number")
                }
                Text(estimatedMinutes > 0 ? ShameTime.format(estimatedMinutes) : "Nothing yet")
                    .font(Theme.mono(18, .heavy))
                    .foregroundStyle(Theme.bone)
                let source = SharedStore.usageSource()
                if source != .nothingYet {
                    Text(source.label.uppercased())
                        .font(Theme.mono(9, .bold))
                        .foregroundStyle(source == .confessed ? Theme.alarm : Theme.faint)
                }
            }
            Spacer()
            if SharedStore.usageSource() == .confessed {
                // A confession wins over auto-tracking all day, so undoing it is one tap.
                Button("Clear", action: onClearConfession)
                    .buttonStyle(BrutalButtonStyle(kind: .secondary, fullWidth: false))
                    .accessibilityLabel("Clear my confession")
            }
            Button("Confess", action: onConfess)
                .buttonStyle(BrutalButtonStyle(kind: .secondary, fullWidth: false))
        }
    }

    @ViewBuilder
    private var autoTracking: some View {
        if screenTime.isAutoTracking {
            HStack(spacing: 8) {
                Circle().fill(Theme.alarm).frame(width: 6, height: 6)
                Text("AUTO-TRACKING · EVERY 15 MIN")
                    .font(Theme.mono(10, .heavy))
                    .foregroundStyle(Theme.dim)
                Spacer()
                Button("Edit") { showTrackingPicker = true }
                    .buttonStyle(.brutalGhost)
            }
        } else {
            Button {
                showTrackingPicker = true
            } label: {
                Label("Auto-track for widgets", systemImage: "dot.radiowaves.left.and.right")
            }
            .buttonStyle(.brutalSecondary)
        }
        if let trackingError {
            Text(trackingError)
                .font(Theme.body(13, .medium))
                .foregroundStyle(Theme.alarm)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func applyTrackingSelection() {
        if screenTime.trackingSelection.isEmptySelection {
            if screenTime.isAutoTracking { screenTime.stopAutoTracking() }
            return
        }
        do {
            try screenTime.startAutoTracking()
            trackingError = nil
            Haptics.success()
        } catch {
            trackingError = error.localizedDescription
            Haptics.error()
        }
    }

    private var notAuthorized: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Screen Time access is off.")
                .font(Theme.display(24))
                .foregroundStyle(Theme.bone)
            Text(screenTime.lastError ?? "Grant access to see today's damage.")
                .font(Theme.body(15))
                .foregroundStyle(Theme.dim)
                .fixedSize(horizontal: false, vertical: true)
            Button("Grant access") {
                Task { await screenTime.requestAuthorization() }
            }
            .buttonStyle(.brutal)
            Button("Use sample data") { screenTime.enableDemoMode() }
                .buttonStyle(.brutalGhost)
        }
    }
}

/// Mirrors the report extension's layout using `DemoData`.
struct MockUsageReport: View {
    let persona: Persona

    private var total: Int { DemoData.totalMinutes }
    private var tier: UsageTier { UsageTier(minutes: total) }
    private var roast: String {
        AppRoast.headline(UsageFacts(
            totalMinutes: total,
            topAppName: DemoData.topApps.first?.name,
            topAppMinutes: DemoData.topApps.first?.minutes ?? 0,
            pickups: DemoData.pickups
        ), persona: persona)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(ShameTime.format(total))
                .font(Theme.display(64))
                .foregroundStyle(Theme.alarm)
                .monospacedDigit()
            HStack {
                Text(tier.label)
                    .font(Theme.mono(11, .heavy))
                    .foregroundStyle(Theme.bone)
                Spacer()
                Text("\(DemoData.pickups) PICKUPS")
                    .font(Theme.mono(11, .bold))
                    .foregroundStyle(Theme.dim)
            }
            SeverityMeter(tier: tier)

            Text("“\(roast)”")
                .font(Theme.body(17, .semibold))
                .foregroundStyle(Theme.bone)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 4)

            SectionLabel(text: "Top offenders")
            VStack(spacing: 8) {
                ForEach(Array(DemoData.topApps.prefix(4).enumerated()), id: \.offset) { index, app in
                    OffenderRow(rank: index + 1, name: app.name, minutes: app.minutes, maxMinutes: DemoData.topApps[0].minutes)
                }
            }
        }
    }
}

struct OffenderRow: View {
    let rank: Int
    let name: String
    let minutes: Int
    let maxMinutes: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(String(format: "%02d", rank))
                    .font(Theme.mono(11, .heavy))
                    .foregroundStyle(Theme.faint)
                Text(name)
                    .font(Theme.body(15, .medium))
                    .foregroundStyle(Theme.bone)
                    .lineLimit(1)
                Spacer()
                Text(ShameTime.format(minutes))
                    .font(Theme.mono(13, .heavy))
                    .foregroundStyle(Theme.bone)
            }
            GeometryReader { proxy in
                Rectangle()
                    .fill(rank == 1 ? Theme.alarm : Theme.bone.opacity(0.4))
                    .frame(width: proxy.size.width * CGFloat(minutes) / CGFloat(max(maxMinutes, 1)))
            }
            .frame(height: 3)
        }
    }
}
