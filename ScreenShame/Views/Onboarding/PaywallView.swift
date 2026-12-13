import SwiftUI

/// Hard paywall for the one-time lifetime unlock ($3.99 in the US, set per country in App Store Connect). Used at the end of onboarding and as a sheet.
struct PaywallView: View {
    enum Context {
        case onboarding  // shows "Continue with Limited Free Version"
        case sheet       // shows a close button
        case comeback    // a sheet shown once when a free user returns on a later day
    }

    let context: Context
    let onFinish: () -> Void

    @Environment(StoreManager.self) private var store
    @AppStorage(SharedKeys.persona, store: AppGroup.defaults) private var personaRaw = Persona.freeDefault.rawValue
    @State private var previewIndex = 0

    private var persona: Persona { Persona(rawValue: personaRaw) ?? .freeDefault }
    private let previewMinutes = 438 // 7h 18m

    var body: some View {
        ZStack {
            BrutalBackground()

            VStack(spacing: 0) {
                if context != .onboarding {
                    HStack {
                        Spacer()
                        Button {
                            onFinish()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .heavy))
                                .foregroundStyle(Theme.dim)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.hapticPlain)
                        .accessibilityLabel("Close")
                    }
                    .padding(.horizontal, 8)
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        header
                        previews
                        features
                    }
                    .padding(Theme.padding)
                }
                .scrollIndicators(.hidden)

                actions
                    .padding(.horizontal, Theme.padding)
                    .padding(.bottom, 8)
            }
        }
        .task {
            // Reinstalls and restores: someone who already owns Lifetime never sees the pitch.
            if store.isPremium { return onFinish() }
            await store.loadProducts()
        }
        .onChange(of: store.isPremium) { _, premium in
            if premium {
                Haptics.success()
                onFinish()
            }
        }
        .alert(
            "Purchase problem",
            isPresented: Binding(
                get: { if case .failed = store.purchaseState { true } else { false } },
                set: { if !$0 { store.clearError() } }
            ),
            actions: { Button("OK", role: .cancel) { store.clearError() } },
            message: {
                if case .failed(let message) = store.purchaseState { Text(message) }
            }
        )
    }

    private var headline: String {
        switch context {
        case .onboarding: "Keep \(persona.callName) on your case."
        case .sheet: "Make the shame permanent."
        case .comeback: "Still scrolling? Make it stop."
        }
    }

    // MARK: Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("PAY ONCE · NO SUBSCRIPTION")
                .font(Theme.mono(10, .heavy))
                .tracking(1)
                .foregroundStyle(Theme.bone)
                .padding(.horizontal, 7)
                .padding(.vertical, 4)
                .overlay(Rectangle().strokeBorder(Theme.bone.opacity(0.5), lineWidth: Theme.hairline))
            Text(headline)
                .font(Theme.display(40))
                .foregroundStyle(Theme.bone)
                .fixedSize(horizontal: false, vertical: true)
            Text("Live roasts on your Lock Screen, and a hard block on your worst apps.")
                .font(Theme.body(17))
                .foregroundStyle(Theme.dim)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var previews: some View {
        VStack(spacing: 10) {
            TabView(selection: $previewIndex) {
                LockScreenPreview(minutes: previewMinutes, persona: persona)
                    .tag(0)
                ShieldPreview(persona: persona)
                    .tag(1)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 340)
            .overlay(Rectangle().strokeBorder(Theme.border, lineWidth: Theme.hairline))

            HStack(spacing: 8) {
                previewTab("LOCK SCREEN", index: 0)
                previewTab("APP BLOCKER", index: 1)
            }
        }
    }

    private func previewTab(_ title: String, index: Int) -> some View {
        Button {
            withAnimation { previewIndex = index }
        } label: {
            Text(title)
                .font(Theme.mono(11, .heavy))
                .foregroundStyle(previewIndex == index ? Theme.black : Theme.dim)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(previewIndex == index ? Theme.bone : .clear)
                .overlay(Rectangle().strokeBorder(Theme.border, lineWidth: Theme.hairline))
        }
        .buttonStyle(.hapticPlain)
    }

    private var features: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionLabel(text: "Lifetime gets you")
            VStack(alignment: .leading, spacing: 12) {
                featureRow("Live roasts on your Lock Screen and Home Screen")
                featureRow("An app blocker that gets meaner every time and takes 12 hours to disarm")
                featureRow("An adult-site filter that takes 12 hours to switch off")
                featureRow("All \(Persona.allCases.count) roast styles, from Toxic Ex to Future You")
                featureRow("No watermark on your Shame Cards")
            }
            Text("Free version: the Realist roast style and one watermarked widget.")
                .font(Theme.body(13))
                .foregroundStyle(Theme.faint)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func featureRow(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: "checkmark")
                .font(.system(size: 13, weight: .heavy))
                .foregroundStyle(Theme.bone)
                .frame(width: 18)
            Text(text)
                .font(Theme.body(16, .medium))
                .foregroundStyle(Theme.bone)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var actions: some View {
        VStack(spacing: 6) {
            Button {
                Task { await store.purchase() }
            } label: {
                HStack {
                    if store.purchaseState == .purchasing {
                        ProgressView().tint(Theme.black)
                    } else {
                        Text(store.unlockTitle)
                    }
                }
            }
            .buttonStyle(.brutal)
            .disabled(store.isBusy)

            Text("One payment, yours for life. Costs less than a coffee.")
                .font(Theme.body(13))
                .foregroundStyle(Theme.dim)
                .multilineTextAlignment(.center)

            if store.purchaseState == .pending {
                Text("Purchase pending approval (Ask to Buy).")
                    .font(Theme.body(13))
                    .foregroundStyle(Theme.dim)
            }

            HStack {
                if context == .onboarding {
                    Button("Continue with Limited Free Version", action: onFinish)
                        .buttonStyle(.brutalGhost)
                }
                Spacer(minLength: 0)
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
            }

            LegalLinks()

            if context == .onboarding && !persona.isFree {
                Text("Free version uses \(Persona.freeDefault.displayName). \(persona.displayName) needs Lifetime.")
                    .font(Theme.body(12))
                    .foregroundStyle(Theme.faint)
                    .multilineTextAlignment(.center)
            }
        }
    }
}

// MARK: - Legal links

/// Privacy Policy and Terms of Use links shown under every purchase button (App Review requirement).
struct LegalLinks: View {
    var body: some View {
        HStack(spacing: 6) {
            Link("Privacy Policy", destination: AppLinks.privacy)
            Text("·")
            Link("Terms of Use", destination: AppLinks.terms)
        }
        .font(Theme.body(13))
        .foregroundStyle(Theme.faint)
        .tint(Theme.faint)
        .buttonStyle(.hapticPlain)
    }
}

// MARK: - Live previews

/// Mock Lock Screen showing the rectangular + inline widgets.
struct LockScreenPreview: View {
    let minutes: Int
    let persona: Persona

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x1A0000), Theme.black], startPoint: .top, endPoint: .bottom)

            VStack(spacing: 6) {
                Text("💀 \(ShameTime.format(minutes)) wasted")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.bone.opacity(0.85))
                Text(Date.now, format: .dateTime.hour().minute())
                    .font(.system(size: 76, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.bone.opacity(0.9))

                VStack(alignment: .leading, spacing: 2) {
                    Text("\(ShameTime.format(minutes)) • \(RoastEngine.shortRoast(minutes: minutes, persona: persona))")
                        .font(.system(size: 15, weight: .heavy, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(RoastEngine.widgetRoast(minutes: minutes, persona: persona))
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(3)
                        .foregroundStyle(Theme.bone.opacity(0.75))
                }
                .foregroundStyle(Theme.bone)
                .padding(10)
                .frame(width: 250, alignment: .leading)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                .padding(.top, 6)

                Spacer()
            }
            .padding(.top, 28)
        }
    }
}

/// Mock of the custom Shield screen.
struct ShieldPreview: View {
    let persona: Persona

    var body: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 52, weight: .heavy))
                .foregroundStyle(Theme.alarm)
            Text(RoastEngine.shieldTitle(persona: persona))
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.bone)
                .multilineTextAlignment(.center)
            Text(RoastEngine.shieldSubtitle(persona: persona, limitMinutes: 60, appName: "TikTok"))
                .font(Theme.body(14))
                .foregroundStyle(Theme.bone)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            Text("Open it again and it gets meaner.")
                .font(Theme.mono(10, .heavy))
                .foregroundStyle(Theme.alarm)
                .textCase(.uppercase)
            Spacer()
            Text(RoastEngine.shieldButton(attempt: 1))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.bone)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Theme.alarm, in: RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
        }
        .background(Theme.black)
    }
}
