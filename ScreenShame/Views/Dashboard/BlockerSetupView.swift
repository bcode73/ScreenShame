import FamilyControls
import SwiftUI

/// Doomscroll Blocker: pick apps, pick a limit, arm the shield.
struct BlockerSetupView: View {
    let onRequireUpgrade: () -> Void

    @Environment(StoreManager.self) private var store
    @Environment(ScreenTimeManager.self) private var screenTime
    @State private var showPicker = false
    @State private var errorMessage: String?

    var body: some View {
        @Bindable var screenTime = screenTime

        VStack(alignment: .leading, spacing: 16) {
            HStack {
                SectionLabel(text: "Doomscroll blocker")
                Spacer()
                if !store.isPremium { LockBadge() }
                else if screenTime.isBlockerEnabled { BrutalTag(text: "Armed", filled: true) }
            }

            Text(screenTime.isBlockerEnabled
                 ? "Shield drops after \(ShameTime.formatLimit(screenTime.dailyLimitMinutes)) a day."
                 : "Hard-block your worst apps and sites when you hit your limit.")
                .font(Theme.display(22))
                .foregroundStyle(Theme.bone)
                .fixedSize(horizontal: false, vertical: true)

            // 1. Apps
            Button {
                guard store.isPremium else { return onRequireUpgrade() }
                showPicker = true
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
                        Button {
                            guard store.isPremium else { return onRequireUpgrade() }
                            screenTime.dailyLimitMinutes = option
                        } label: {
                            Text(ShameTime.formatLimit(option))
                                .font(Theme.mono(13, .heavy))
                                .foregroundStyle(selected ? Theme.black : Theme.bone)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(selected ? Theme.alarm : Color.clear)
                                .overlay(Rectangle().strokeBorder(Theme.border, lineWidth: Theme.hairline))
                        }
                        .buttonStyle(.hapticPlain)
                    }
                }
            }

            // 3. Arm
            if screenTime.isBlockerEnabled {
                Button("Disarm blocker") {
                    screenTime.disableBlocker()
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
            selection: $screenTime.selection
        )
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
                showPicker = true
            }
        }
    }
}
