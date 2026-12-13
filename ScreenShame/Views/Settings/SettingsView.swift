import SwiftUI
import WidgetKit

struct SettingsView: View {
    let onRequireUpgrade: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(StoreManager.self) private var store
    @Environment(ScreenTimeManager.self) private var screenTime
    @Environment(NotificationManager.self) private var notifications

    @AppStorage(SharedKeys.persona, store: AppGroup.defaults) private var personaRaw = Persona.freeDefault.rawValue
    @AppStorage(SharedKeys.hasOnboarded, store: AppGroup.defaults) private var hasOnboarded = true
    @State private var confirmReset = false

    private var selected: Persona { Persona(rawValue: personaRaw) ?? .freeDefault }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    personaSection
                    purchaseSection
                    screenTimeSection
                    aboutSection
                }
                .padding(16)
            }
            .background(BrutalBackground())
            .navigationTitle("SETTINGS")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("DONE") { dismiss() }
                        .font(Theme.mono(13, .heavy))
                        .foregroundStyle(Theme.alarm)
                        .buttonStyle(.hapticPlain)
                }
            }
            .confirmationDialog("Restart onboarding?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Restart", role: .destructive) {
                    dismiss()
                    hasOnboarded = false
                }
            }
        }
    }

    private var personaSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: "Roast persona")
            ForEach(Persona.allCases) { persona in
                let locked = !persona.isAvailable(isPremium: store.isPremium)
                PersonaCard(persona: persona, isSelected: persona == selected && !locked, isLocked: locked) {
                    if locked {
                        onRequireUpgrade()
                    } else {
                        personaRaw = persona.rawValue
                        WidgetCenter.shared.reloadAllTimelines()
                        // Re-queue the nightly roasts in the new voice.
                        Task { await notifications.refresh() }
                    }
                }
            }
        }
    }

    private var purchaseSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: "Lifetime Shame")
            if store.isPremium {
                HStack {
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.alarm)
                    Text("UNLOCKED FOREVER. NO EXCUSES LEFT.")
                        .font(Theme.mono(13, .heavy))
                        .foregroundStyle(Theme.bone)
                }
            } else {
                Button("Unlock Lifetime Shame for \(store.displayPrice)", action: onRequireUpgrade)
                    .buttonStyle(.brutal)
            }
            Button {
                Task { await store.restorePurchases() }
            } label: {
                if store.purchaseState == .restoring {
                    ProgressView().tint(Theme.bone)
                } else {
                    Text("Restore Purchases")
                }
            }
            .buttonStyle(.brutalSecondary)
            .disabled(store.isBusy)

            if case .failed(let message) = store.purchaseState {
                Text(message)
                    .font(Theme.mono(11, .semibold))
                    .foregroundStyle(Theme.alarm)
            }
        }
        .brutalCard()
    }

    private var screenTimeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: "Screen Time")
            row("Access", value: screenTime.isAuthorized ? "GRANTED" : "NOT GRANTED")
            row("Blocker", value: screenTime.isBlockerEnabled ? "ARMED" : "OFF")

            // Preview Mode is for when Screen Time access is missing. With real access it would
            // only hide the user's real numbers behind sample ones.
            if !screenTime.isAuthorized || ScreenTimeManager.isSimulator {
                Toggle(isOn: Binding(
                    get: { screenTime.isDemoMode },
                    set: { screenTime.setDemoMode($0) }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("PREVIEW MODE")
                            .font(Theme.mono(13, .heavy))
                            .foregroundStyle(Theme.bone)
                        Text(ScreenTimeManager.isSimulator ? "Always on in the Simulator." : "Fake data for testing the UI.")
                            .font(Theme.mono(10, .medium))
                            .foregroundStyle(Theme.dim)
                    }
                }
                .tint(Theme.alarm)
                .disabled(ScreenTimeManager.isSimulator)
                .onChange(of: screenTime.isDemoMode) { _, _ in Haptics.impact(.rigid) }
            }

            if !screenTime.isAuthorized && !ScreenTimeManager.isSimulator {
                Button("Grant Screen Time access") {
                    Task { await screenTime.requestAuthorization() }
                }
                .buttonStyle(.brutalSecondary)
            }
        }
        .brutalCard()
    }

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: "About")
            Text("Doomroast runs entirely on your phone. There are no accounts or servers, and we collect no analytics. Apple doesn't even tell us which apps you picked.")
                .font(Theme.mono(11, .medium))
                .foregroundStyle(Theme.dim)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 0) {
                linkRow("Privacy Policy", icon: "hand.raised.fill", url: AppLinks.privacy)
                linkRow("Terms of Use", icon: "doc.text.fill", url: AppLinks.terms)
                linkRow("Help & FAQ", icon: "questionmark.circle.fill", url: AppLinks.support)
                linkRow("Email support", icon: "envelope.fill", url: AppLinks.supportEmail)
                linkRow("Website", icon: "globe", url: AppLinks.website)
            }
            row("Roasts in library", value: "\(RoastEngine.totalRoastCount)")
            row("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
            Button("Restart onboarding") { confirmReset = true }
                .buttonStyle(.brutalGhost)
        }
        .brutalCard()
    }

    private func linkRow(_ title: String, icon: String, url: URL) -> some View {
        Link(destination: url) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.alarm)
                    .frame(width: 20)
                Text(title.uppercased())
                    .font(Theme.mono(12, .bold))
                    .foregroundStyle(Theme.bone)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundStyle(Theme.dim)
            }
            .padding(.vertical, 12)
            .overlay(alignment: .bottom) { Hairline() }
        }
        .buttonStyle(.hapticPlain)
    }

    private func row(_ title: String, value: String) -> some View {
        HStack {
            Text(title.uppercased())
                .font(Theme.mono(12, .bold))
                .foregroundStyle(Theme.dim)
            Spacer()
            Text(value)
                .font(Theme.mono(12, .heavy))
                .foregroundStyle(Theme.bone)
        }
    }
}
