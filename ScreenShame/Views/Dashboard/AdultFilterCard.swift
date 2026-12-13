import SwiftUI

/// Always-on adult-site filter. On is instant; off takes 12 hours and can be cancelled.
struct AdultFilterCard: View {
    let onRequireUpgrade: () -> Void

    @Environment(StoreManager.self) private var store
    @Environment(ScreenTimeManager.self) private var screenTime
    @State private var confirmOff = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                SectionLabel(text: "Adult-site filter")
                Spacer()
                if !store.isPremium {
                    LockBadge()
                } else if screenTime.isAdultFilterOn {
                    BrutalTag(text: "On 24/7", filled: true)
                }
            }

            Text(headline)
                .font(Theme.display(22))
                .foregroundStyle(Theme.bone)
                .fixedSize(horizontal: false, vertical: true)

            Text("Uses Apple's built-in adult content filter in Safari, all day, separate from your daily limit. Switching it off takes 12 hours, so a late-night urge can't undo it.")
                .font(Theme.mono(11, .medium))
                .foregroundStyle(Theme.dim)
                .fixedSize(horizontal: false, vertical: true)

            if let offAt = screenTime.adultFilterOffAt, screenTime.isAdultFilterOn {
                countdown(until: offAt)
            } else if screenTime.isAdultFilterOn {
                Button("Turn off (takes 12 hours)") { confirmOff = true }
                    .buttonStyle(.brutalGhost)
            } else {
                Button(store.isPremium ? "Block adult sites" : "Unlock the filter") { turnOn() }
                    .buttonStyle(.brutal)
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(Theme.mono(11, .semibold))
                    .foregroundStyle(Theme.alarm)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .brutalCard(highlighted: screenTime.isAdultFilterOn)
        .confirmationDialog(
            "Start the 12-hour countdown?",
            isPresented: $confirmOff,
            titleVisibility: .visible
        ) {
            Button("Start countdown", role: .destructive) {
                screenTime.requestAdultFilterOff()
                Haptics.warning()
            }
            Button("Keep it on", role: .cancel) { Haptics.success() }
        } message: {
            Text("The filter stays on for 12 more hours. You can cancel any time before then.")
        }
    }

    private var headline: String {
        if screenTime.adultFilterOffAt != nil, screenTime.isAdultFilterOn {
            return "Switching off soon. Still sure?"
        }
        return screenTime.isAdultFilterOn
            ? "Adult sites are blocked. Day and night."
            : "Block adult sites. Day and night."
    }

    private func countdown(until offAt: Date) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("SWITCHES OFF IN")
                .font(Theme.mono(10, .heavy))
                .tracking(1)
                .foregroundStyle(Theme.dim)
            Text(offAt, style: .timer)
                .font(Theme.display(40))
                .foregroundStyle(Theme.alarm)
                .monospacedDigit()

            Text("At \(offAt.formatted(date: .omitted, time: .shortened)). Until then, adult sites stay blocked.")
                .font(Theme.mono(11, .medium))
                .foregroundStyle(Theme.dim)
                .fixedSize(horizontal: false, vertical: true)

            Button("Keep it on") {
                screenTime.cancelAdultFilterOff()
                Haptics.success()
            }
            .buttonStyle(.brutal)
        }
        // If the app is open when the countdown ends, finish switching off right away.
        .task(id: offAt) {
            let wait = offAt.timeIntervalSinceNow
            if wait > 0 { try? await Task.sleep(for: .seconds(wait + 1)) }
            guard !Task.isCancelled else { return }
            screenTime.reloadSharedState()
        }
    }

    private func turnOn() {
        guard store.isPremium else { return onRequireUpgrade() }
        do {
            try screenTime.enableAdultFilter(isPremium: store.isPremium)
            errorMessage = nil
            Haptics.success()
        } catch {
            errorMessage = error.localizedDescription
            Haptics.error()
        }
    }
}
