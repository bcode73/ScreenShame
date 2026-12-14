import SwiftUI

/// Screenshot host for the App Store images. It's a separate app target (project-screenshots.yml)
/// that the screenshot workflow builds for the Simulator. It is never shipped.
///
/// Screen Time doesn't run in the Simulator, so every screen uses sample data, and the parts
/// that only exist on a device (widgets, the block screen, the Screen Time reveal) are drawn
/// from the same SwiftUI views and copy the real ones use.
///
/// Pick the screen with a launch argument: `-shot reveal`.
@main
struct ShotsApp: App {
    @State private var store: StoreManager
    @State private var screenTime: ScreenTimeManager
    @State private var notifications = NotificationManager()
    private let shot: Shot

    init() {
        let shot = Shot.current
        shot.prepare()
        self.shot = shot
        _store = State(initialValue: StoreManager())
        _screenTime = State(initialValue: ScreenTimeManager())
        Self.configureAppearance()
    }

    var body: some Scene {
        WindowGroup {
            ShotStage(shot: shot)
                .environment(store)
                .environment(screenTime)
                .environment(notifications)
                .preferredColorScheme(.dark)
                .tint(Theme.alarm)
        }
    }

    /// Same navigation bar look as the app.
    private static func configureAppearance() {
        let mono = UIFont.monospacedSystemFont(ofSize: 15, weight: .heavy)
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        navAppearance.backgroundColor = Theme.UIColors.black
        navAppearance.shadowColor = Theme.UIColors.border
        navAppearance.titleTextAttributes = [.foregroundColor: Theme.UIColors.bone, .font: mono]
        navAppearance.largeTitleTextAttributes = [
            .foregroundColor: Theme.UIColors.bone,
            .font: UIFont.monospacedSystemFont(ofSize: 30, weight: .heavy),
        ]
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
    }
}

/// One App Store screenshot.
enum Shot: String, CaseIterable {
    case reveal, shield, home, dashboard, lock, personas, share, paywall

    static var current: Shot {
        let args = ProcessInfo.processInfo.arguments
        if let index = args.firstIndex(of: "-shot"), index + 1 < args.count,
           let shot = Shot(rawValue: args[index + 1]) {
            return shot
        }
        return .dashboard
    }

    /// Sample state, written before any manager reads it.
    @MainActor
    func prepare() {
        SharedStore.hasOnboarded = true
        SharedStore.isDemoMode = true
        SharedStore.persona = ShotData.persona
        // The paywall is only shown to free users.
        SharedStore.isPremium = self != .paywall
        SharedStore.isBlockerEnabled = true
        SharedStore.blockerOffAt = nil
        SharedStore.dailyLimitMinutes = 60
        SharedStore.adultFilterEnabled = true
        SharedStore.adultFilterOffAt = nil
        StoreManager.screenshotPrice = "$3.99"
        UsageCardView.hidesSampleTag = true
    }
}

/// The numbers on the drawn screens. The dashboard and the persona screen use the app's own
/// Preview Mode data (DemoData).
enum ShotData {
    static let persona: Persona = .toxicEx
    static let minutes = 438 // 7h 18m
    static let guessMinutes = 150
    static let topApp = "TikTok"
    static let topAppMinutes = 151

    static var entry: ShameEntry {
        ShameEntry(
            date: .now, minutes: minutes, persona: persona,
            isPremium: true, isDemo: false, isTracking: true,
            isAutoTracking: true, limitMinutes: 120
        )
    }
}
