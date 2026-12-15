import StoreKit
import SwiftUI
import WidgetKit

/// Main dashboard. Today's damage up top, then short rows that open the controls in sheets,
/// so the screen stays about a screen and a half long.
struct ContentView: View {
    @Environment(StoreManager.self) private var store
    @Environment(ScreenTimeManager.self) private var screenTime
    @Environment(NotificationManager.self) private var notifications
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.requestReview) private var requestReview

    @AppStorage(SharedKeys.persona, store: AppGroup.defaults) private var personaRaw = Persona.freeDefault.rawValue

    /// Detail screens opened from the dashboard rows.
    enum Detail: String, Identifiable {
        case blocker, adultFilter, share, widgets
        var id: String { rawValue }
    }

    @State private var showPaywall = false
    @State private var paywallContext: PaywallView.Context = .sheet
    @State private var showSettings = false
    @State private var showConfess = false
    @State private var showPersonas = false
    @State private var detail: Detail?
    @State private var nightlyWorking = false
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
                VStack(spacing: 12) {
                    header

                    if !store.isPremium {
                        upgradeBanner
                    }

                    UsageCardView(
                        persona: persona,
                        estimatedMinutes: todayMinutes,
                        isDemo: screenTime.isDemoMode,
                        onConfess: { showConfess = true },
                        onClearConfession: clearConfession,
                        onShare: { detail = .share }
                    )

                    GroupHeading(text: "Protection")
                    RowGroup {
                        NavRow(
                            icon: "shield.lefthalf.filled",
                            title: "App blocker",
                            status: blockerStatus,
                            statusColor: screenTime.isBlockerEnabled && store.isPremium ? Theme.alarm : Theme.dim,
                            locked: !store.isPremium
                        ) { detail = .blocker }
                        Hairline()
                        NavRow(
                            icon: "eye.slash",
                            title: "Adult-site filter",
                            status: adultFilterStatus,
                            statusColor: screenTime.isAdultFilterOn && store.isPremium ? Theme.alarm : Theme.dim,
                            locked: !store.isPremium
                        ) { detail = .adultFilter }
                    }

                    GroupHeading(text: "More")
                    RowGroup {
                        nightlyRow
                        Hairline()
                        NavRow(icon: "rectangle.on.rectangle", title: "Widgets", status: widgetsStatus) {
                            detail = .widgets
                        }
                    }

                    footer
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
            .background(BrutalBackground())
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(item: $detail) { item in
            detailSheet(item)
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
                .presentationDetents([.fraction(0.75), .large])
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
        // When a 12-hour countdown ends with the app open, finish it so the rows update.
        .task(id: nextCooldownEnd) {
            guard let end = nextCooldownEnd else { return }
            let wait = end.timeIntervalSinceNow
            if wait > 0 { try? await Task.sleep(for: .seconds(wait + 1)) }
            guard !Task.isCancelled else { return }
            screenTime.reloadSharedState()
        }
    }

    // MARK: Rows

    private var blockerStatus: Text {
        guard store.isPremium else { return Text("Blocks apps when time runs out") }
        if screenTime.isBlockerEnabled, let offAt = screenTime.blockerOffAt {
            return Text("Disarms in ") + Text(offAt, style: .timer)
        }
        guard screenTime.isBlockerEnabled else { return Text("Off") }
        return Text("Armed · \(ShameTime.formatLimit(screenTime.dailyLimitMinutes)) a day")
    }

    private var adultFilterStatus: Text {
        guard store.isPremium else { return Text("Blocks adult sites in every browser") }
        if screenTime.isAdultFilterOn, let offAt = screenTime.adultFilterOffAt {
            return Text("Off in ") + Text(offAt, style: .timer)
        }
        return Text(screenTime.isAdultFilterOn ? "On all day" : "Off")
    }

    private var widgetsStatus: Text {
        if !store.isPremium { return Text("Live numbers need Lifetime") }
        if screenTime.isAuthorized && !screenTime.isAutoTracking { return Text("Turn on auto-tracking first") }
        return Text("Lock Screen and Home Screen")
    }

    private var nightlyRow: some View {
        RowLabel(icon: "moon.fill", title: "Nightly roast", status: nightlyStatus) {
            if notifications.isBlockedBySystem {
                Button("Settings") { notifications.openSystemSettings() }
                    .buttonStyle(.brutalGhost)
            } else {
                Toggle("Nightly roast", isOn: nightlyBinding)
                    .labelsHidden()
                    .tint(Theme.alarm)
                    .disabled(nightlyWorking)
            }
        }
    }

    private var nightlyStatus: Text {
        if notifications.isActive { return Text("Every night at 9 PM") }
        if notifications.isBlockedBySystem { return Text("Notifications are off in iOS") }
        return Text("\(persona.callNameCapitalized) checks in at 9 PM")
    }

    private var nightlyBinding: Binding<Bool> {
        Binding(
            get: { notifications.isActive },
            set: { isOn in
                Task {
                    nightlyWorking = true
                    if isOn {
                        let enabled = await notifications.enable()
                        if enabled { Haptics.success() } else { Haptics.warning() }
                    } else {
                        await notifications.disable()
                    }
                    nightlyWorking = false
                }
            }
        )
    }

    private var nextCooldownEnd: Date? {
        [screenTime.blockerOffAt, screenTime.adultFilterOffAt].compactMap { $0 }.min()
    }

    // MARK: Detail sheets

    @ViewBuilder
    private func detailSheet(_ item: Detail) -> some View {
        switch item {
        case .blocker:
            DetailSheet(title: "APP BLOCKER") {
                BlockerSetupView(onRequireUpgrade: upgradeFromDetail)
            }
        case .adultFilter:
            DetailSheet(title: "ADULT-SITE FILTER") {
                AdultFilterCard(onRequireUpgrade: upgradeFromDetail)
            }
        case .share:
            DetailSheet(title: "SHAME CARD") {
                ShareCardSection(
                    minutes: todayMinutes,
                    persona: persona,
                    isPremium: store.isPremium,
                    onConfess: { switchSheet { showConfess = true } }
                )
            }
        case .widgets:
            DetailSheet(title: "WIDGETS") {
                WidgetGuideView(isPremium: store.isPremium)
            }
        }
    }

    private func upgradeFromDetail() {
        switchSheet { showPaywall = true }
    }

    /// Drops today's confession so the widgets go back to auto-tracking.
    private func clearConfession() {
        SharedStore.setConfessedMinutes(0)
        WidgetCenter.shared.reloadAllTimelines()
        Haptics.success()
        refreshToken += 1
    }

    /// Closes the open detail sheet, then opens something else once it's gone.
    private func switchSheet(_ open: @escaping () -> Void) {
        detail = nil
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            open()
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
        guard !showPaywall, !showSettings, !showConfess, !showPersonas, detail == nil,
              PaywallPrompter.shouldOfferComeback(isPremium: store.isPremium) else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1))
            paywallContext = .comeback
            showPaywall = true
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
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
            Button {
                showPersonas = true
            } label: {
                HStack(spacing: 5) {
                    Text("\(persona.emoji) \(persona.shortName)")
                        .lineLimit(1)
                        .fixedSize()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .heavy))
                }
                .font(Theme.mono(11, .heavy))
                .foregroundStyle(Theme.bone)
                .padding(.horizontal, 10)
                .frame(height: 38)
                .background(Theme.surface)
                .overlay(Rectangle().strokeBorder(Theme.border, lineWidth: Theme.hairline))
            }
            .buttonStyle(.hapticPlain)
            .accessibilityLabel("Roast style: \(persona.displayName). Change")
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(Theme.dim)
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.hapticPlain)
            .accessibilityLabel("Settings")
        }
        .padding(.top, 12)
        .padding(.bottom, 4)
    }

    private var upgradeLine: String {
        store.displayPrice.map { "Unlock everything for \($0), once" } ?? "Unlock everything, once"
    }

    private var upgradeBanner: some View {
        Button {
            showPaywall = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "lock.open.fill")
                    .font(.system(size: 15, weight: .heavy))
                Text(upgradeLine)
                    .font(Theme.mono(13, .heavy))
                    .textCase(.uppercase)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 4)
                Image(systemName: "arrow.right")
                    .font(.system(size: 14, weight: .heavy))
            }
            .foregroundStyle(Theme.black)
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .background(Theme.alarm)
        }
        .buttonStyle(.hapticPlain)
    }

    private var footer: some View {
        Text("EVERYTHING STAYS ON THIS PHONE, INCLUDING THE SHAME")
            .font(Theme.mono(9, .bold))
            .tracking(1)
            .foregroundStyle(Theme.faint)
            .multilineTextAlignment(.center)
            .padding(.top, 12)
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
