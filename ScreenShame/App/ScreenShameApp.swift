import SwiftUI
import WidgetKit

@main
struct ScreenShameApp: App {
    @State private var store = StoreManager()
    @State private var screenTime = ScreenTimeManager()
    @State private var notifications = NotificationManager()
    @AppStorage(SharedKeys.hasOnboarded, store: AppGroup.defaults) private var hasOnboarded = false
    @Environment(\.scenePhase) private var scenePhase

    init() {
        Self.configureAppearance()
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if hasOnboarded {
                    ContentView()
                        .transition(.opacity)
                } else {
                    OnboardingView()
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.3), value: hasOnboarded)
            .environment(store)
            .environment(screenTime)
            .environment(notifications)
            .preferredColorScheme(.dark)
            .tint(Theme.alarm)
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                screenTime.refreshAuthorizationStatus()
                screenTime.reloadSharedState()
                Task {
                    await store.refreshEntitlements()
                    // Tops up the week of nightly roasts, in the current persona's voice.
                    await notifications.refresh()
                }
                // Newer block screen lines from the website, at most every 6 hours.
                Task { await LineUpdates.refreshIfDue() }
                WidgetCenter.shared.reloadAllTimelines()
            }
            .onChange(of: store.isPremium) { _, _ in
                // A refund takes the blocker down behind ScreenTimeManager's back.
                screenTime.reloadSharedState()
                Task { await notifications.refresh() }
            }
        }
    }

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
