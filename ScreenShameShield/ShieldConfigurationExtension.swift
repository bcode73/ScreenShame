import ManagedSettings
import ManagedSettingsUI
import UIKit

/// Customizes the system block screen shown over shielded apps and websites:
/// pitch-black background, red warning icon, and lines that get harsher every time the
/// user comes back to a blocked app on the same day. Popular apps get lines of their own.
final class ShieldConfigurationExtension: ShieldConfigurationDataSource {

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        makeConfiguration(
            targetName: application.localizedDisplayName,
            kind: kind(of: application, isGame: false)
        )
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        let isGame = (category.localizedDisplayName ?? "").localizedCaseInsensitiveContains("game")
        return makeConfiguration(
            targetName: application.localizedDisplayName ?? category.localizedDisplayName,
            kind: kind(of: application, isGame: isGame)
        )
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        makeConfiguration(
            targetName: webDomain.domain.map(AppRoast.Kind.displayDomain),
            kind: webDomain.domain.flatMap(AppRoast.Kind.init(siteDomain:)),
            isAdult: AppRoast.isAdultDomain(webDomain.domain ?? "")
        )
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        makeConfiguration(
            targetName: webDomain.domain.map(AppRoast.Kind.displayDomain) ?? category.localizedDisplayName,
            kind: webDomain.domain.flatMap(AppRoast.Kind.init(siteDomain:)),
            isAdult: AppRoast.isAdultDomain(webDomain.domain ?? "")
        )
    }

    /// Popular apps get block screen lines of their own (see `ShieldLines`).
    private func kind(of application: Application, isGame: Bool) -> AppRoast.Kind? {
        AppRoast.Kind(bundleID: application.bundleIdentifier, name: application.localizedDisplayName ?? "", isGame: isGame)
    }

    // MARK: - Builder

    /// `kind`: what the app or site is, for apps with lines of their own.
    /// `isAdult`: an adult site. It gets its own casual lines that never name the site.
    private func makeConfiguration(targetName: String?, kind: AppRoast.Kind? = nil, isAdult: Bool = false) -> ShieldConfiguration {
        let persona = SharedStore.effectivePersona
        // The roast escalates each time the user comes back to something blocked on the
        // same day. Close taps are counted by the ShieldAction extension; every appearance
        // of this screen is counted here, so swiping home and reopening the app counts too.
        let attempt = max(SharedStore.grassTouches() + 1, SharedStore.recordShieldView())
        // Vary the lines per app so repeated attempts don't feel canned.
        let salt = ShieldLines.salt(for: targetName)
        let title: String
        let subtitle: String
        let button: String
        if isAdult {
            title = RoastEngine.adultShieldTitle(attempt: attempt, salt: salt)
            subtitle = RoastEngine.adultShieldSubtitle(attempt: attempt, salt: salt)
            button = RoastEngine.adultShieldButton(attempt: attempt)
        } else {
            let screen = ShieldLines.screen(
                persona: persona,
                limitMinutes: SharedStore.dailyLimitMinutes,
                appName: targetName,
                kind: kind,
                attempt: attempt,
                salt: salt
            )
            title = screen.title
            subtitle = screen.subtitle
            button = screen.button
        }

        return ShieldConfiguration(
            // No blur: a blur over black renders as grey. The design calls for pure #000000.
            backgroundBlurStyle: nil,
            backgroundColor: Theme.UIColors.black,
            icon: warningIcon,
            title: ShieldConfiguration.Label(text: title, color: attempt > 1 ? Theme.UIColors.alarm : Theme.UIColors.bone),
            subtitle: ShieldConfiguration.Label(text: subtitle, color: Theme.UIColors.bone),
            primaryButtonLabel: ShieldConfiguration.Label(text: button, color: Theme.UIColors.bone),
            primaryButtonBackgroundColor: Theme.UIColors.alarm,
            secondaryButtonLabel: nil
        )
    }

    private var warningIcon: UIImage? {
        let config = UIImage.SymbolConfiguration(pointSize: 64, weight: .heavy)
        return UIImage(systemName: "exclamationmark.triangle.fill", withConfiguration: config)?
            .withTintColor(Theme.UIColors.alarm, renderingMode: .alwaysOriginal)
    }
}
