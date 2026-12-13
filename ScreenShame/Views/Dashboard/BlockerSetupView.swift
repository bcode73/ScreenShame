import FamilyControls
import SwiftUI

/// Doomscroll Blocker: pick apps, pick a limit, arm the shield.
/// Disarming takes 12 hours, and while armed the blocker can only get stricter.
struct BlockerSetupView: View {
    let onRequireUpgrade: () -> Void

    @Environment(StoreManager.self) private var store
    @Environment(ScreenTimeManager.self) private var screenTime
    @State private var showPicker = false
    /// What the picker edits. Applied when it closes, if the change is allowed.
    @State private var draft = FamilyActivitySelection()
    @State private var confirmDisarm = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                SectionLabel(text: "Doomscroll blocker")
                Spacer()
                if !store.isPremium { LockBadge() }
                else if screenTime.isBlockerEnabled { BrutalTag(text: "Armed", filled: true) }
            }

            Text(headline)
                .font(Theme.display(22))
                .foregroundStyle(Theme.bone)
                .fixedSize(horizontal: false, vertical: true)

            // 1. Apps
            Button {
                openPicker()
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("01 · TARGETS")
                            .font(Theme.mono(10, .heavy))
                            .foregroundStyle(Theme.alarm)
                        Text(screenTime.selectionSummary.uppercased())
                            .font(Theme.mono(14, .bold))
                            .foregroundStyle(Theme.bone)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(Theme.dim)
                }
                .padding(14)
                .overlay(Rectangle().strokeBorder(Theme.border, lineWidth: Theme.hairline))
            }
            .buttonStyle(.hapticPlain)

            // 2. Limit
            VStack(alignment: .leading, spacing: 8) {
                Text("02 · DAILY LIMIT")
                    .font(Theme.mono(10, .heavy))
                    .foregroundStyle(Theme.alarm)
                HStack(spacing: 0) {
                    ForEach(ScreenTimeManager.limitOptions, id: \.self) { option in
                        let selected = option == screenTime.dailyLimitMinutes
                        let allowed = screenTime.allowsLimitChange(to: option)
                        Button {
                            setLimit(option)
                        } label: {
                            Text(ShameTime.formatLimit(option))
                                .font(Theme.mono(13, .heavy))
                                .foregroundStyle(selected ? Theme.black : (allowed ? Theme.bone : Theme.faint))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(selected ? Theme.alarm : Color.clear)
                                .overlay(Rectangle().strokeBorder(Theme.border, lineWidth: Theme.hairline))
                        }
                        .buttonStyle(.hapticPlain)
                    }
                }
            }

            if screenTime.isEnforcing {
                Text("While armed you can add apps and lower the limit. Anything looser waits for the 12-hour disarm.")
                    .font(Theme.mono(10, .medium))
                    .foregroundStyle(Theme.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // 3. Arm
            if screenTime.isBlockerEnabled, let offAt = screenTime.blockerOffAt {
                countdown(until: offAt)
            } else if screenTime.isEnforcing {
                Button("Disarm (takes 12 hours)") { confirmDisarm = true }
                    .buttonStyle(.brutalGhost)
            } else if screenTime.isBlockerEnabled {
                // Preview Mode: nothing is really blocked, so no countdown.
                Button("Disarm blocker") {
                    screenTime.disarmWithoutCooldown()
                    Haptics.warning()
                }
                .buttonStyle(.brutalSecondary)
            } else {
                Button(store.isPremium ? "Arm the shield" : "Unlock the shield") {
                    arm()
                }
                .buttonStyle(.brutal)
            }

            if let message = errorMessage ?? screenTime.lastError {
                Text(message)
                    .font(Theme.mono(11, .semibold))
                    .foregroundStyle(Theme.alarm)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 6) {
                Image(systemName: "leaf.fill")
                Text("TOUCHED GRASS TODAY: \(SharedStore.grassTouches())×")
            }
            .font(Theme.mono(10, .bold))
            .foregroundStyle(Theme.dim)

            if screenTime.isDemoMode {
                Text("Preview Mode: selection & limits are saved, but nothing is actually blocked until Screen Time access is granted on a real device.")
                    .font(Theme.mono(10, .medium))
                    .foregroundStyle(Theme.faint)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .brutalCard(highlighted: screenTime.isBlockerEnabled)
        .familyActivityPicker(
            headerText: "Pick the apps and sites that are ruining your life.",
            footerText: "Pick a whole category and its websites get blocked in Safari too, so the browser is no way around it. Everything locks once you hit your daily limit.",
            isPresented: $showPicker,
            selection: $draft
        )
        .onChange(of: showPicker) { _, isOpen in
            if !isOpen { applyDraft() }
        }
        .confirmationDialog(
            "Start the 12-hour countdown?",
            isPresented: $confirmDisarm,
            titleVisibility: .visible
        ) {
            Button("Start countdown", role: .destructive) {
                screenTime.requestDisarm()
                Haptics.warning()
            }
            Button("Keep it armed", role: .cancel) { Haptics.success() }
        } message: {
            Text("The blocker stays armed for 12 more hours. You can cancel any time before then.")
        }
    }

    private var headline: String {
        guard screenTime.isBlockerEnabled else {
            return "Hard-block your worst apps and sites when you hit your limit."
        }
        if screenTime.blockerOffAt != nil { return "Disarming soon. Still sure?" }
        return "Shield drops after \(ShameTime.formatLimit(screenTime.dailyLimitMinutes)) a day."
    }

    private func countdown(until offAt: Date) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("DISARMS IN")
                .font(Theme.mono(10, .heavy))
                .tracking(1)
                .foregroundStyle(Theme.dim)
            Text(offAt, style: .timer)
                .font(Theme.display(40))
                .foregroundStyle(Theme.alarm)
                .monospacedDigit()

            Text("At \(offAt.formatted(date: .omitted, time: .shortened)). Until then, the blocker stays armed.")
                .font(Theme.mono(11, .medium))
                .foregroundStyle(Theme.dim)
                .fixedSize(horizontal: false, vertical: true)

            Button("Keep it armed") {
                screenTime.cancelDisarm()
                Haptics.success()
            }
            .buttonStyle(.brutal)
        }
        // If the app is open when the countdown ends, finish disarming right away.
        .task(id: offAt) {
            let wait = offAt.timeIntervalSinceNow
            if wait > 0 { try? await Task.sleep(for: .seconds(wait + 1)) }
            guard !Task.isCancelled else { return }
            screenTime.reloadSharedState()
        }
    }

    private func openPicker() {
        guard store.isPremium else { return onRequireUpgrade() }
        draft = screenTime.selection
        showPicker = true
    }

    private func applyDraft() {
        guard !draft.hasSameTargets(as: screenTime.selection) else { return }
        guard screenTime.allowsSelectionChange(to: draft) else {
            errorMessage = "Armed. You can add apps, not remove them. Disarm first (takes 12 hours)."
            Haptics.error()
            return
        }
        screenTime.selection = draft
        errorMessage = nil
    }

    private func setLimit(_ minutes: Int) {
        guard store.isPremium else { return onRequireUpgrade() }
        guard screenTime.allowsLimitChange(to: minutes) else {
            errorMessage = "Armed. You can lower the limit, not raise it. Disarm first (takes 12 hours)."
            Haptics.error()
            return
        }
        screenTime.dailyLimitMinutes = minutes
        errorMessage = nil
    }

    private func arm() {
        guard store.isPremium else { return onRequireUpgrade() }
        do {
            try screenTime.enableBlocker(isPremium: store.isPremium)
            errorMessage = nil
            Haptics.success()
        } catch {
            errorMessage = error.localizedDescription
            Haptics.error()
            if let screenTimeError = error as? ScreenTimeManager.ScreenTimeError,
               case .emptySelection = screenTimeError {
                openPicker()
            }
        }
    }
}
