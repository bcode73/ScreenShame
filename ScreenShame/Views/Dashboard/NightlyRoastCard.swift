import SwiftUI

/// Dashboard card for the opt-in 9pm roast notification.
struct NightlyRoastCard: View {
    let persona: Persona

    @Environment(NotificationManager.self) private var notifications
    @State private var isWorking = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionLabel(text: "Nightly roast")
                Spacer()
                if notifications.isActive { BrutalTag(text: "On · 9 PM", filled: true) }
            }

            Text(notifications.isActive
                 ? "\(persona.callNameCapitalized) checks in every night at 9."
                 : "Let \(persona.callName) check on you every night at 9.")
                .font(Theme.display(22))
                .foregroundStyle(Theme.bone)
                .fixedSize(horizontal: false, vertical: true)

            Text("“\(RoastEngine.nightlyNudge(persona: persona))”")
                .font(Theme.mono(12, .medium))
                .foregroundStyle(Theme.dim)
                .fixedSize(horizontal: false, vertical: true)

            if notifications.isActive {
                Button("Turn off nightly roasts") {
                    Task { await notifications.disable() }
                }
                .buttonStyle(.brutalGhost)
            } else if notifications.isBlockedBySystem {
                Text("Notifications are off for Doomroast in iOS Settings.")
                    .font(Theme.mono(11, .semibold))
                    .foregroundStyle(Theme.alarm)
                Button("Open Settings") { notifications.openSystemSettings() }
                    .buttonStyle(.brutalSecondary)
            } else {
                Button {
                    Task {
                        isWorking = true
                        let on = await notifications.enable()
                        isWorking = false
                        if on { Haptics.success() } else { Haptics.warning() }
                    }
                } label: {
                    if isWorking {
                        ProgressView().tint(Theme.bone)
                    } else {
                        Text("Roast me every night")
                    }
                }
                .buttonStyle(.brutalSecondary)
                .disabled(isWorking)
            }
        }
        .brutalCard(highlighted: notifications.isActive)
    }
}
