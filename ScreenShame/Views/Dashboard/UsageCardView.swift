import DeviceActivity
import FamilyControls
import SwiftUI

/// "Live Usage" card: embeds the sandboxed DeviceActivityReport (real data) or a mock in Preview Mode.
struct UsageCardView: View {
    let persona: Persona
    let estimatedMinutes: Int
    let isDemo: Bool
    let onConfess: () -> Void

    @Environment(ScreenTimeManager.self) private var screenTime
    @State private var showTrackingPicker = false
    @State private var trackingError: String?

    /// Today, all devices of this user (individual authorization).
    private var todayFilter: DeviceActivityFilter {
        let interval = Calendar.current.dateInterval(of: .day, for: .now)
            ?? DateInterval(start: Calendar.current.startOfDay(for: .now), duration: 86_400)
        return DeviceActivityFilter(segment: .daily(during: interval), users: .all, devices: .init([.iPhone, .iPad]))
    }

    var body: some View {
        @Bindable var screenTime = screenTime

        VStack(alignment: .leading, spacing: 14) {
            HStack {
                SectionLabel(text: "Live usage · today", accent: true)
                Spacer()
                if isDemo { BrutalTag(text: "Mock data") }
            }

            if isDemo {
                MockUsageReport(persona: persona)
            } else if screenTime.isAuthorized {
                DeviceActivityReport(.totalActivity, filter: todayFilter)
                    .frame(minHeight: 380)
                    .background(Theme.surface)
            } else {
                notAuthorized
            }

            Hairline()

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(screenTime.isAutoTracking ? "AUTO-TRACKED TODAY" : "SHARED WITH WIDGETS")
                        .font(Theme.mono(10, .bold))
                        .foregroundStyle(Theme.dim)
                    Text(estimatedMinutes > 0 ? ShameTime.format(estimatedMinutes) : "NONE YET")
                        .font(Theme.mono(18, .heavy))
                        .foregroundStyle(Theme.bone)
                }
                Spacer()
                Button("Confess total", action: onConfess)
                    .buttonStyle(BrutalButtonStyle(kind: .secondary, fullWidth: false))
                    .disabled(isDemo)
            }

            if !isDemo && screenTime.isAuthorized {
                autoTracking
            }

            Text("Apple keeps exact Screen Time sealed inside the report above. Widgets and Shame Cards use auto-tracking (in 15-minute steps) or the total you confess, whichever is higher.")
                .font(Theme.mono(10, .medium))
                .foregroundStyle(Theme.faint)
                .fixedSize(horizontal: false, vertical: true)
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
    }

    @ViewBuilder
    private var autoTracking: some View {
        if screenTime.isAutoTracking {
            HStack(spacing: 8) {
                Circle().fill(Theme.alarm).frame(width: 7, height: 7)
                Text("AUTO-TRACKING ON · EVERY 15 MIN")
                    .font(Theme.mono(10, .heavy))
                    .foregroundStyle(Theme.bone)
                Spacer()
                Button("Edit") { showTrackingPicker = true }
                    .buttonStyle(.brutalGhost)
            }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    showTrackingPicker = true
                } label: {
                    Label("Auto-track my screen time", systemImage: "dot.radiowaves.left.and.right")
                }
                .buttonStyle(.brutal)
                Text("One tap and your widgets count your real screen time on their own. Pick “All Apps & Categories” on the next screen.")
                    .font(Theme.mono(11, .medium))
                    .foregroundStyle(Theme.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        if let trackingError {
            Text(trackingError)
                .font(Theme.mono(11, .semibold))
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
                .font(Theme.display(22))
                .foregroundStyle(Theme.bone)
            Text(screenTime.lastError ?? "Grant access to see today's damage.")
                .font(Theme.mono(12, .medium))
                .foregroundStyle(Theme.dim)
            HStack(spacing: 8) {
                Button("Grant access") {
                    Task { await screenTime.requestAuthorization() }
                }
                .buttonStyle(.brutal)
                Button("Preview mode") { screenTime.enableDemoMode() }
                    .buttonStyle(.brutalSecondary)
            }
        }
    }
}

/// Mirrors the report extension's layout using `DemoData`.
struct MockUsageReport: View {
    let persona: Persona

    private var total: Int { DemoData.totalMinutes }
    private var tier: UsageTier { UsageTier(minutes: total) }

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

            Text("“\(RoastEngine.roast(minutes: total, persona: persona))”")
                .font(Theme.mono(15, .semibold))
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
                    .foregroundStyle(Theme.alarm)
                Text(name.uppercased())
                    .font(Theme.mono(13, .bold))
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
