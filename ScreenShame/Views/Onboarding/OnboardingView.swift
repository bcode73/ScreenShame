import DeviceActivity
import SwiftUI

/// Onboarding: Hook → Permission → Persona → Reveal (real roast) → Paywall.
struct OnboardingView: View {
    enum Step: Int, CaseIterable {
        case hook, permission, persona, reveal, paywall
    }

    @State private var step: Step = .hook
    @AppStorage(SharedKeys.hasOnboarded, store: AppGroup.defaults) private var hasOnboarded = false

    var body: some View {
        ZStack {
            BrutalBackground()

            VStack(spacing: 0) {
                progressBar
                    .padding(.horizontal, Theme.padding)
                    .padding(.top, 8)

                Group {
                    switch step {
                    case .hook:
                        HookStepView { advance() }
                    case .permission:
                        PermissionStepView { advance() }
                    case .persona:
                        PersonaStepView { advance() }
                    case .reveal:
                        RevealStepView { advance() }
                    case .paywall:
                        PaywallView(context: .onboarding) { finish() }
                    }
                }
                .id(step)
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .leading).combined(with: .opacity)
                ))
            }
        }
    }

    private var progressBar: some View {
        HStack(spacing: 6) {
            ForEach(Step.allCases, id: \.rawValue) { item in
                Rectangle()
                    .fill(item.rawValue <= step.rawValue ? Theme.alarm : Theme.border)
                    .frame(height: 3)
            }
        }
        .animation(.easeInOut, value: step)
        .accessibilityElement()
        .accessibilityLabel("Step \(step.rawValue + 1) of \(Step.allCases.count)")
    }

    private func advance() {
        guard let next = Step(rawValue: step.rawValue + 1) else { return finish() }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) { step = next }
    }

    private func finish() {
        Haptics.success()
        hasOnboarded = true
    }
}

// MARK: - Step 1: Hook

struct HookStepView: View {
    let onContinue: () -> Void

    @State private var counter = 0
    @State private var revealed = false
    private let target = DemoData.totalMinutes

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer()

            Text("DOOMROAST")
                .font(Theme.mono(12, .heavy))
                .tracking(4)
                .foregroundStyle(Theme.alarm)
                .padding(.bottom, 24)

            Text("Your phone is stealing your life.")
                .font(Theme.display(46))
                .foregroundStyle(Theme.bone)
                .minimumScaleFactor(0.6)
                .fixedSize(horizontal: false, vertical: true)

            Text("Let’s see how bad it actually is.")
                .font(Theme.mono(17, .medium))
                .foregroundStyle(Theme.dim)
                .padding(.top, 16)

            Hairline().padding(.vertical, 32)

            VStack(alignment: .leading, spacing: 6) {
                Text("IF YOUR DAY LOOKS LIKE THIS:")
                    .font(Theme.mono(11, .bold))
                    .foregroundStyle(Theme.dim)
                Text(ShameTime.format(counter))
                    .font(Theme.display(64))
                    .monospacedDigit()
                    .foregroundStyle(Theme.alarm)
                    .contentTransition(.numericText())
                Text(revealed ? "THAT'S \(ShameTime.daysPerYear(minutesPerDay: target)) DAYS A YEAR ON YOUR PHONE." : " ")
                    .font(Theme.mono(13, .heavy))
                    .foregroundStyle(Theme.bone)
            }

            Spacer()

            Button("Show me the damage", action: onContinue)
                .buttonStyle(.brutal)
        }
        .padding(Theme.padding)
        .task { await countUp() }
    }

    private func countUp() async {
        let steps = 40
        for i in 1...steps {
            try? await Task.sleep(for: .milliseconds(25))
            withAnimation(.linear(duration: 0.025)) { counter = target * i / steps }
        }
        Haptics.impact(.heavy)
        withAnimation { revealed = true }
    }
}

// MARK: - Step 2: Permission

struct PermissionStepView: View {
    let onContinue: () -> Void

    @Environment(ScreenTimeManager.self) private var screenTime
    @State private var isRequesting = false
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer()

            Image(systemName: "hourglass.bottomhalf.filled")
                .font(.system(size: 56, weight: .heavy))
                .foregroundStyle(Theme.alarm)
                .padding(.bottom, 24)

            Text("Let us watch.")
                .font(Theme.display(44))
                .foregroundStyle(Theme.bone)

            Text("Doomroast needs Screen Time access to measure the carnage and block your worst apps.")
                .font(Theme.mono(15, .medium))
                .foregroundStyle(Theme.dim)
                .padding(.top, 12)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 14) {
                bullet("lock.shield", "Everything runs on your phone and nothing gets uploaded.")
                bullet("eye.slash", "Apple hides your app picks from us, so we never see them.")
                bullet("xmark.octagon", "You can revoke access anytime in Settings.")
            }
            .padding(.top, 28)

            if failed || ScreenTimeManager.isSimulator {
                VStack(alignment: .leading, spacing: 8) {
                    SectionLabel(text: ScreenTimeManager.isSimulator ? "Simulator detected" : "Access unavailable", accent: true)
                    Text(screenTime.lastError ?? "Screen Time APIs don't run in the Simulator. Use Preview Mode to test the UI with realistic fake data.")
                        .font(Theme.mono(12, .medium))
                        .foregroundStyle(Theme.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .brutalCard(highlighted: true)
                .padding(.top, 24)
            }

            Spacer()

            VStack(spacing: 10) {
                Button {
                    Task { await request() }
                } label: {
                    if isRequesting {
                        ProgressView().tint(Theme.black)
                    } else {
                        Text(screenTime.isAuthorized ? "Access granted. Continue" : "Grant Screen Time access")
                    }
                }
                .buttonStyle(.brutal)
                .disabled(isRequesting)

                if failed || ScreenTimeManager.isSimulator {
                    Button("Continue in Preview Mode") {
                        screenTime.enableDemoMode()
                        onContinue()
                    }
                    .buttonStyle(.brutalSecondary)
                }
            }
        }
        .padding(Theme.padding)
    }

    private func bullet(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Theme.alarm)
                .frame(width: 22)
            Text(text)
                .font(Theme.mono(13, .medium))
                .foregroundStyle(Theme.bone)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func request() async {
        if screenTime.isAuthorized { return onContinue() }
        isRequesting = true
        let granted = await screenTime.requestAuthorization()
        isRequesting = false
        if granted {
            Haptics.success()
            onContinue()
        } else {
            Haptics.error()
            withAnimation { failed = true }
        }
    }
}

// MARK: - Step 4: Reveal (the roast lands before the paywall)

struct RevealStepView: View {
    let onContinue: () -> Void

    @Environment(ScreenTimeManager.self) private var screenTime
    @AppStorage(SharedKeys.persona, store: AppGroup.defaults) private var personaRaw = Persona.freeDefault.rawValue
    @State private var showButton = false

    private var persona: Persona { Persona(rawValue: personaRaw) ?? .freeDefault }

    /// The last 7 full days plus today, one segment per day. The report averages the full
    /// days, so a morning install still gets roasted for a typical day, not 20 minutes.
    private var weekFilter: DeviceActivityFilter {
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: .now)
        let start = calendar.date(byAdding: .day, value: -7, to: startOfToday) ?? startOfToday
        let end = calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? .now
        return DeviceActivityFilter(
            segment: .daily(during: DateInterval(start: start, end: end)),
            users: .all,
            devices: .init([.iPhone, .iPad])
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("The verdict is in.")
                .font(Theme.display(36))
                .foregroundStyle(Theme.bone)
                .padding(.top, 24)
                .padding(.bottom, 20)

            ScrollView {
                if screenTime.isDemoMode || !screenTime.isAuthorized {
                    ShameRevealContent(
                        minutes: DemoData.totalMinutes,
                        persona: persona,
                        topAppName: DemoData.topApps.first?.name,
                        topAppMinutes: DemoData.topApps.first?.minutes ?? 0,
                        pickups: DemoData.pickups,
                        isSample: true
                    )
                } else {
                    // Real Screen Time, rendered by the sandboxed report extension.
                    DeviceActivityReport(.shameReveal, filter: weekFilter)
                        .frame(minHeight: 560)
                }
            }
            .scrollIndicators(.hidden)

            if !screenTime.isDemoMode && screenTime.isAuthorized {
                Text("Screenshot this. Your group chat deserves to know.")
                    .font(Theme.mono(11, .bold))
                    .foregroundStyle(Theme.dim)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .opacity(showButton ? 1 : 0)
            }

            Button("Okay. I need help.", action: onContinue)
                .buttonStyle(.brutal)
                .opacity(showButton ? 1 : 0)
                .disabled(!showButton)
        }
        .padding(.horizontal, Theme.padding)
        .padding(.bottom, Theme.padding)
        .task {
            // Let the roast land before offering a way out.
            try? await Task.sleep(for: .milliseconds(1200))
            Haptics.impact(.heavy)
            withAnimation(.easeOut(duration: 0.3)) { showButton = true }
        }
    }
}

// MARK: - Step 3: Persona

struct PersonaStepView: View {
    let onContinue: () -> Void

    @AppStorage(SharedKeys.persona, store: AppGroup.defaults) private var personaRaw = Persona.freeDefault.rawValue

    private var selected: Persona { Persona(rawValue: personaRaw) ?? .freeDefault }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Pick your abuser.")
                .font(Theme.display(40))
                .foregroundStyle(Theme.bone)
                .padding(.top, 28)
            Text("Who should roast you every time you pick up your phone?")
                .font(Theme.mono(14, .medium))
                .foregroundStyle(Theme.dim)
                .padding(.top, 8)

            ScrollView {
                VStack(spacing: 12) {
                    ForEach(Persona.allCases) { persona in
                        PersonaCard(persona: persona, isSelected: persona == selected) {
                            personaRaw = persona.rawValue
                        }
                    }
                }
                .padding(.vertical, 20)
            }
            .scrollIndicators(.hidden)

            Button("This one. Roast me.", action: onContinue)
                .buttonStyle(.brutal)
        }
        .padding(.horizontal, Theme.padding)
        .padding(.bottom, Theme.padding)
    }
}

struct PersonaCard: View {
    let persona: Persona
    let isSelected: Bool
    var isLocked: Bool = false
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(persona.emoji).font(.system(size: 22))
                    Text(persona.displayName.uppercased())
                        .font(Theme.mono(14, .heavy))
                        .foregroundStyle(Theme.bone)
                    Spacer()
                    if isLocked {
                        LockBadge()
                    } else {
                        Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(isSelected ? Theme.alarm : Theme.border)
                    }
                }
                Text("“\(persona.sampleRoast)”")
                    .font(Theme.mono(13, .medium))
                    .foregroundStyle(isSelected ? Theme.bone : Theme.dim)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text(persona.tagline)
                    .font(Theme.mono(10, .bold))
                    .foregroundStyle(Theme.faint)
                    .textCase(.uppercase)
            }
            .brutalCard(highlighted: isSelected)
        }
        .buttonStyle(.hapticPlain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
