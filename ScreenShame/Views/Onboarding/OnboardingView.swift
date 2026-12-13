import DeviceActivity
import SwiftUI

/// Onboarding: Hook → Persona → Guess → Permission → Reveal (real roast) → Paywall.
/// The persona and the guess come before the Screen Time prompt, so by the time iOS asks,
/// the user already wants to know the answer.
struct OnboardingView: View {
    enum Step: Int, CaseIterable {
        case hook, persona, guess, permission, reveal, paywall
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
                    case .persona:
                        PersonaStepView { advance() }
                    case .guess:
                        GuessStepView { advance() }
                    case .permission:
                        PermissionStepView { advance() }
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

// MARK: - Step 4: Permission

struct PermissionStepView: View {
    let onContinue: () -> Void

    @Environment(ScreenTimeManager.self) private var screenTime
    @AppStorage(SharedKeys.persona, store: AppGroup.defaults) private var personaRaw = Persona.freeDefault.rawValue
    @State private var isRequesting = false
    @State private var failed = false

    private var persona: Persona { Persona(rawValue: personaRaw) ?? .freeDefault }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer()

            Image(systemName: "hourglass.bottomhalf.filled")
                .font(.system(size: 56, weight: .heavy))
                .foregroundStyle(Theme.alarm)
                .padding(.bottom, 24)

            Text("Let \(persona.callName) check your phone.")
                .font(Theme.display(40))
                .foregroundStyle(Theme.bone)
                .fixedSize(horizontal: false, vertical: true)

            Text("Screen Time access shows your real number and lets Doomroast block your worst apps.")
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
                if !screenTime.isAuthorized && !ScreenTimeManager.isSimulator {
                    Text("iOS will ask for Face ID or your passcode. That's Apple protecting your data.")
                        .font(Theme.mono(11, .semibold))
                        .foregroundStyle(Theme.dim)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button {
                    Task { await request() }
                } label: {
                    if isRequesting {
                        ProgressView().tint(Theme.black)
                    } else {
                        Text(screenTime.isAuthorized ? "Access granted. Continue" : "Check my real number")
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

// MARK: - Step 5: Reveal (the roast lands before the paywall)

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
                        .frame(minHeight: 660)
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

            ChallengeLink()
                .opacity(showButton ? 1 : 0)
                .disabled(!showButton)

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

// MARK: - Step 2: Persona

struct PersonaStepView: View {
    let onContinue: () -> Void

    @Environment(StoreManager.self) private var store
    @AppStorage(SharedKeys.persona, store: AppGroup.defaults) private var personaRaw = Persona.freeDefault.rawValue

    private var selected: Persona { Persona(rawValue: personaRaw) ?? .freeDefault }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Pick your roaster.")
                .font(Theme.display(40))
                .foregroundStyle(Theme.bone)
                .minimumScaleFactor(0.7)
                .padding(.top, 28)
            Text("\(Persona.allCases.count) styles. Tap one to hear how it talks to you.")
                .font(Theme.mono(14, .medium))
                .foregroundStyle(Theme.dim)
                .padding(.top, 8)
                .fixedSize(horizontal: false, vertical: true)

            ScrollView {
                // Every style can be tried here. The paywall comes next, and the free
                // version falls back to the Realist.
                PersonaPicker(active: selected, highlighted: selected, isPremium: store.isPremium) { persona in
                    personaRaw = persona.rawValue
                }
                .padding(.vertical, 20)
            }
            .scrollIndicators(.hidden)

            Button("\(selected.emoji) This one. Roast me.", action: onContinue)
                .buttonStyle(.brutal)
        }
        .padding(.horizontal, Theme.padding)
        .padding(.bottom, Theme.padding)
    }
}

// MARK: - Step 3: Guess

/// "How much do you think?" Sets up the gap the reveal shows: "You guessed 2h. Off by 4h 42m."
struct GuessStepView: View {
    let onContinue: () -> Void

    @AppStorage(SharedKeys.persona, store: AppGroup.defaults) private var personaRaw = Persona.freeDefault.rawValue
    @State private var guess: Double = 180

    private var persona: Persona { Persona(rawValue: personaRaw) ?? .freeDefault }
    private var minutes: Int { Int(guess) }

    private var comment: String {
        switch minutes {
        case ..<90: "Sure you do."
        case ..<180: "Bold claim."
        case ..<300: "Hmm. We'll see."
        case ..<420: "At least you're honest."
        default: "Self-awareness. Respect."
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer()

            Text("QUICK QUESTION")
                .font(Theme.mono(12, .heavy))
                .tracking(3)
                .foregroundStyle(Theme.alarm)
                .padding(.bottom, 16)

            Text("How long are you on your phone a day?")
                .font(Theme.display(38))
                .foregroundStyle(Theme.bone)
                .fixedSize(horizontal: false, vertical: true)

            Text("Guess. \(persona.callNameCapitalized) is about to check.")
                .font(Theme.mono(15, .medium))
                .foregroundStyle(Theme.dim)
                .padding(.top, 12)

            Text(ShameTime.format(minutes))
                .font(Theme.display(72))
                .foregroundStyle(Theme.alarm)
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(.snappy(duration: 0.15), value: minutes)
                .padding(.top, 36)

            Slider(value: $guess, in: 30...720, step: 15)
                .tint(Theme.alarm)
                .onChange(of: minutes) { _, _ in Haptics.impact(.light) }
                .accessibilityLabel("Your guess")
                .accessibilityValue(ShameTime.format(minutes))

            HStack {
                Text("30M")
                Spacer()
                Text("12H")
            }
            .font(Theme.mono(10, .bold))
            .foregroundStyle(Theme.faint)

            Text(comment)
                .font(Theme.mono(13, .heavy))
                .foregroundStyle(Theme.bone)
                .padding(.top, 16)

            Spacer()

            Button("Lock in my guess") {
                SharedStore.guessMinutes = minutes
                onContinue()
            }
            .buttonStyle(.brutal)
        }
        .padding(Theme.padding)
    }
}

// MARK: - Challenge

/// "Dare a friend": shares the App Store link at the moment the roast lands.
struct ChallengeLink: View {
    private var message: String {
        let guess = SharedStore.guessMinutes
        let opener = guess > 0
            ? "I guessed \(ShameTime.format(guess)) a day on my phone. Doomroast checked. I was wrong 💀"
            : "Doomroast just roasted me for my screen time 💀"
        return "\(opener) Bet yours is worse."
    }

    var body: some View {
        ShareLink(item: AppLinks.appStore, message: Text(message)) {
            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                Text("Dare a friend to check theirs")
            }
            .font(Theme.mono(12, .heavy))
            .foregroundStyle(Theme.alarm)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
        }
        .buttonStyle(.hapticPlain)
    }
}
