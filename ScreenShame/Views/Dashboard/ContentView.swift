import StoreKit
import SwiftUI

/// Main dashboard.
struct ContentView: View {
    @Environment(StoreManager.self) private var store
    @Environment(ScreenTimeManager.self) private var screenTime
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.requestReview) private var requestReview

    @AppStorage(SharedKeys.persona, store: AppGroup.defaults) private var personaRaw = Persona.freeDefault.rawValue

    @State private var showPaywall = false
    @State private var paywallContext: PaywallView.Context = .sheet
    @State private var showSettings = false
    @State private var showConfess = false
    @State private var showPersonas = false
    /// Bumped to re-read App Group values written by extensions.
    @State private var refreshToken = 0

    private var persona: Persona {
        let picked = Persona(rawValue: personaRaw) ?? .freeDefault
        return picked.isAvailable(isPremium: store.isPremium) ? picked : .freeDefault
    }

    private var todayMinutes: Int {
        _ = refreshToken
        return SharedStore.minutes()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header

                    if !store.isPremium {
                        upgradeBanner
                    }

                    UsageCardView(
                        persona: persona,
                        estimatedMinutes: todayMinutes,
                        isDemo: screenTime.isDemoMode,
                        onConfess: { showConfess = true }
                    )

                    NightlyRoastCard(persona: persona)

                    BlockerSetupView(onRequireUpgrade: { showPaywall = true })

                    AdultFilterCard(onRequireUpgrade: { showPaywall = true })

                    ShareCardSection(
                        minutes: todayMinutes,
                        persona: persona,
                        isPremium: store.isPremium,
                        onConfess: { showConfess = true }
                    )

                    WidgetGuideView(isPremium: store.isPremium)

                    footer
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
            .background(BrutalBackground())
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(isPresented: $showPaywall, onDismiss: { paywallContext = .sheet }) {
            PaywallView(context: paywallContext) { showPaywall = false }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(onRequireUpgrade: {
                showSettings = false
                Task {
                    try? await Task.sleep(for: .milliseconds(400))
                    showPaywall = true
                }
            })
        }
        .sheet(isPresented: $showPersonas) {
            PersonaSheet(onRequireUpgrade: {
                showPersonas = false
                Task {
                    try? await Task.sleep(for: .milliseconds(400))
                    showPaywall = true
                }
            })
        }
        .sheet(isPresented: $showConfess, onDismiss: { refreshToken += 1 }) {
            ConfessView(persona: persona)
                .presentationDetents([.medium])
        }
        .onOpenURL { url in
            guard url.scheme == AppLinks.scheme else { return }
            if url.host == "paywall", !store.isPremium { showPaywall = true }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                refreshToken += 1
                askForReviewIfDue()
                offerComebackPaywallIfDue()
            }
        }
        .onChange(of: store.isPremium) { _, _ in askForReviewIfDue() }
        .task {
            askForReviewIfDue()
            offerComebackPaywallIfDue()
        }
    }

    /// Right after a purchase, or on the third day someone opens the app.
    private func askForReviewIfDue() {
        guard ReviewPrompter.shouldAskNow() else { return }
        Task { @MainActor in
            // Let the paywall finish dismissing first.
            try? await Task.sleep(for: .seconds(1.5))
            requestReview()
        }
    }

    /// Free users get the paywall once more when they come back on a later day.
    private func offerComebackPaywallIfDue() {
        guard !showPaywall, !showSettings, !showConfess, !showPersonas,
              PaywallPrompter.shouldOfferComeback(isPremium: store.isPremium) else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1))
            paywallContext = .comeback
            showPaywall = true
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("DOOMROAST")
                    .font(Theme.mono(20, .heavy))
                    .tracking(3)
                    .foregroundStyle(Theme.bone)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(Date.now, format: .dateTime.weekday(.wide).month().day())
                    .font(Theme.mono(11, .bold))
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.dim)
            }
            Spacer()
            HStack(spacing: 6) {
                if screenTime.isDemoMode { BrutalTag(text: "Preview") }
                Button {
                    showPersonas = true
                } label: {
                    HStack(spacing: 4) {
                        Text("\(persona.emoji) \(persona.shortName)")
                            .lineLimit(1)
                            .fixedSize()
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .heavy))
                    }
                    .font(Theme.mono(11, .heavy))
                    .foregroundStyle(Theme.bone)
                    .padding(.horizontal, 8)
                    .frame(height: 40)
                    .overlay(Rectangle().strokeBorder(Theme.border, lineWidth: Theme.hairline))
                }
                .buttonStyle(.hapticPlain)
                .accessibilityLabel("Roast style: \(persona.displayName). Change")
            }
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Theme.bone)
                    .frame(width: 40, height: 40)
                    .overlay(Rectangle().strokeBorder(Theme.border, lineWidth: Theme.hairline))
            }
            .buttonStyle(.hapticPlain)
            .accessibilityLabel("Settings")
        }
        .padding(.top, 12)
    }

    private var upgradeLine: String {
        let price = store.displayPrice.map { " for \($0)" } ?? ""
        return "Unlock live widgets, the app blocker and all \(Persona.allCases.count) roast styles\(price), once."
    }

    private var upgradeBanner: some View {
        Button {
            showPaywall = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "lock.open.fill")
                    .font(.system(size: 18, weight: .heavy))
                VStack(alignment: .leading, spacing: 2) {
                    Text("FREE VERSION")
                        .font(Theme.mono(10, .heavy))
                    Text(upgradeLine)
                        .font(Theme.mono(12, .semibold))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "arrow.right")
                    .font(.system(size: 14, weight: .heavy))
            }
            .foregroundStyle(Theme.black)
            .padding(14)
            .background(Theme.alarm)
        }
        .buttonStyle(.hapticPlain)
    }

    private var footer: some View {
        VStack(spacing: 4) {
            Text("EVERYTHING STAYS ON THIS PHONE, INCLUDING THE SHAME")
                .font(Theme.mono(9, .bold))
                .tracking(1)
                .foregroundStyle(Theme.faint)
        }
        .padding(.top, 8)
    }
}

/// Quick roast-style switcher opened from the dashboard header.
struct PersonaSheet: View {
    let onRequireUpgrade: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Who roasts you today?")
                        .font(Theme.display(28))
                        .foregroundStyle(Theme.bone)
                    PersonaSwitcher(onRequireUpgrade: onRequireUpgrade)
                }
                .padding(16)
            }
            .background(BrutalBackground())
            .navigationTitle("ROAST STYLE")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("DONE") { dismiss() }
                        .font(Theme.mono(13, .heavy))
                        .foregroundStyle(Theme.alarm)
                        .buttonStyle(.hapticPlain)
                }
            }
        }
        .presentationDetents([.large])
    }
}
