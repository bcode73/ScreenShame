import SwiftUI

/// Settings, laid out like the dashboard: grey section headings over groups of rows.
struct SettingsView: View {
    let onRequireUpgrade: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(StoreManager.self) private var store
    @Environment(ScreenTimeManager.self) private var screenTime

    @AppStorage(SharedKeys.hasOnboarded, store: AppGroup.defaults) private var hasOnboarded = true
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    GroupHeading(text: "Roast style")
                    PersonaSwitcher(onRequireUpgrade: onRequireUpgrade)

                    GroupHeading(text: "Lifetime Shame")
                    purchaseSection

                    GroupHeading(text: "Screen Time")
                    screenTimeSection

                    GroupHeading(text: "About")
                    aboutSection
                }
                .padding(16)
            }
            .scrollIndicators(.hidden)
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

    // MARK: Lifetime

    private var purchaseSection: some View {
        VStack(spacing: 8) {
            if store.isPremium {
                RowGroup {
                    RowLabel(
                        icon: "checkmark.seal.fill",
                        title: "Unlocked forever",
                        status: Text("No excuses left")
                    ) { EmptyView() }
                }
            } else {
                Button(store.unlockTitle, action: onRequireUpgrade)
                    .buttonStyle(.brutal)
            }

            Button {
                Task { await store.restorePurchases() }
            } label: {
                if store.purchaseState == .restoring {
                    ProgressView().tint(Theme.dim)
                } else {
                    Text("Restore Purchases")
                }
            }
            .buttonStyle(.brutalGhost)
            .disabled(store.isBusy)

            if case .failed(let message) = store.purchaseState {
                Text(message)
                    .font(Theme.body(14, .medium))
                    .foregroundStyle(Theme.alarm)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: Screen Time

    private var blockerStatus: String {
        guard screenTime.isBlockerEnabled else { return "Off" }
        return screenTime.blockerOffAt == nil ? "Armed" : "Disarming"
    }

    private var screenTimeSection: some View {
        VStack(spacing: 8) {
            RowGroup {
                RowLabel(
                    icon: "hourglass",
                    title: "Screen Time access",
                    status: Text(screenTime.isAuthorized ? "Granted" : "Not granted"),
                    statusColor: screenTime.isAuthorized ? Theme.dim : Theme.alarm
                ) { EmptyView() }
                Hairline()
                RowLabel(icon: "shield.lefthalf.filled", title: "App blocker", status: Text(blockerStatus)) {
                    EmptyView()
                }
                Hairline()
                RowLabel(
                    icon: "eye",
                    title: "Preview mode",
                    status: Text(ScreenTimeManager.isSimulator ? "Always on in the Simulator" : "Sample data for testing")
                ) {
                    Toggle("Preview mode", isOn: Binding(
                        get: { screenTime.isDemoMode },
                        set: { screenTime.setDemoMode($0) }
                    ))
                    .labelsHidden()
                    .tint(Theme.alarm)
                    .disabled(ScreenTimeManager.isSimulator)
                }
            }
            .onChange(of: screenTime.isDemoMode) { _, _ in Haptics.impact(.rigid) }

            if !screenTime.isAuthorized && !ScreenTimeManager.isSimulator {
                Button("Grant Screen Time access") {
                    Task { await screenTime.requestAuthorization() }
                }
                .buttonStyle(.brutalSecondary)
            }
        }
    }

    // MARK: About

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Doomroast runs entirely on your phone. No accounts, no servers, no analytics. Apple doesn't even tell us which apps you picked.")
                .font(Theme.body(14))
                .foregroundStyle(Theme.dim)
                .fixedSize(horizontal: false, vertical: true)

            RowGroup {
                linkRow("Privacy Policy", icon: "hand.raised", url: AppLinks.privacy)
                Hairline()
                linkRow("Terms of Use", icon: "doc.text", url: AppLinks.terms)
                Hairline()
                linkRow("Help & FAQ", icon: "questionmark.circle", url: AppLinks.support)
                Hairline()
                linkRow("Email support", icon: "envelope", url: AppLinks.supportEmail)
                Hairline()
                linkRow("Website", icon: "globe", url: AppLinks.website)
            }

            RowGroup {
                RowLabel(icon: "flame", title: "Roasts in library") {
                    value("\(RoastEngine.totalRoastCount)")
                }
                Hairline()
                RowLabel(icon: "info.circle", title: "Version") {
                    value(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                }
            }

            Button("Restart onboarding") { confirmReset = true }
                .buttonStyle(.brutalGhost)
        }
    }

    private func linkRow(_ title: String, icon: String, url: URL) -> some View {
        Link(destination: url) {
            RowLabel(icon: icon, title: title) {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(Theme.faint)
            }
        }
        .buttonStyle(.hapticPlain)
    }

    private func value(_ text: String) -> some View {
        Text(text)
            .font(Theme.mono(13, .heavy))
            .foregroundStyle(Theme.dim)
    }
}
