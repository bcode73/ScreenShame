import Foundation

/// Single source of truth for the App Group shared by the app and every extension.
enum AppGroup {
    static let identifier = "group.com.samsec.screenshame"

    /// Falls back to `.standard` only if the App Group entitlement is missing,
    /// so a misconfigured build still runs (state just won't be shared).
    static let defaults: UserDefaults = UserDefaults(suiteName: identifier) ?? .standard
}

/// Every key written to the shared `UserDefaults` suite.
enum SharedKeys {
    static let hasOnboarded = "ss.hasOnboarded"
    static let persona = "ss.persona"
    static let isPremium = "ss.isPremium"
    static let demoMode = "ss.demoMode"
    static let dailyLimitMinutes = "ss.dailyLimitMinutes"
    static let blockerEnabled = "ss.blockerEnabled"
    static let selection = "ss.familyActivitySelection"
    static let trackedMinutes = "ss.trackedMinutes"
    static let trackedDay = "ss.trackedDay"
    static let confessedMinutes = "ss.confessedMinutes"
    static let confessedDay = "ss.confessedDay"
    static let grassTouches = "ss.grassTouches"
    static let grassDay = "ss.grassDay"
    static let limitHitDay = "ss.limitHitDay"
    static let shieldViews = "ss.shieldViews"
    static let shieldViewsDay = "ss.shieldViewsDay"
    static let lastShieldViewAt = "ss.lastShieldViewAt"
    /// Block screen lines downloaded from the website (see `LineUpdates`).
    static let linesPayload = "ss.linesPayload"
    static let linesRevision = "ss.linesRevision"
    static let linesCheckedAt = "ss.linesCheckedAt"
    static let nightlyRoasts = "ss.nightlyRoasts"
    static let guessMinutes = "ss.guessMinutes"
    static let adultFilter = "ss.adultFilter"
    static let adultFilterOffAt = "ss.adultFilterOffAt"
    static let blockerOffAt = "ss.blockerOffAt"
    static let autoTracking = "ss.autoTracking"
    static let trackingSelection = "ss.trackingSelection"
    static let totalMinutes = "ss.totalMinutes"
    static let totalDay = "ss.totalDay"
    static let roastVariant = "ss.roastVariant"
}

/// Deep links used by widgets to open specific parts of the app.
enum AppLinks {
    static let scheme = "screenshame"
    static let paywall = URL(string: "screenshame://paywall")!
    static let dashboard = URL(string: "screenshame://dashboard")!

    /// The App Store page. Share messages link here so friends land one tap from Get.
    static let appStore = URL(string: "https://apps.apple.com/app/id6846573750")!

    // Public website (Cloudflare Pages). Also entered in App Store Connect.
    static let website = URL(string: "https://doomroast.samsec-studio.com")!
    static let privacy = URL(string: "https://doomroast.samsec-studio.com/privacy")!
    static let terms = URL(string: "https://doomroast.samsec-studio.com/terms")!
    static let support = URL(string: "https://doomroast.samsec-studio.com/support")!
    static let supportEmail = URL(string: "mailto:support@samsec-studio.com?subject=Doomroast%20support")!
}
