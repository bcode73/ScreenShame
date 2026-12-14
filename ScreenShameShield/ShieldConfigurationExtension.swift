import ManagedSettings
import ManagedSettingsUI
import UIKit

/// Customizes the system block screen shown over shielded apps and websites:
/// pitch-black background, red warning icon, and a persona roast that gets harsher
/// every time the user comes back to a blocked app on the same day.
final class ShieldConfigurationExtension: ShieldConfigurationDataSource {

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        makeConfiguration(targetName: application.localizedDisplayName)
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        makeConfiguration(targetName: application.localizedDisplayName ?? category.localizedDisplayName)
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        makeConfiguration(
            targetName: webDomain.domain.map(AppRoast.Kind.displayDomain),
            isAdult: AppRoast.isAdultDomain(webDomain.domain ?? "")
        )
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        makeConfiguration(
            targetName: webDomain.domain.map(AppRoast.Kind.displayDomain) ?? category.localizedDisplayName,
            isAdult: AppRoast.isAdultDomain(webDomain.domain ?? "")
        )
    }

    // MARK: - Builder

    /// `isAdult`: an adult site. It gets its own casual lines that never name the site.
    private func makeConfiguration(targetName: String?, isAdult: Bool = false) -> ShieldConfiguration {
        let persona = SharedStore.effectivePersona
        // The roast escalates each time the user comes back to something blocked on the
        // same day. Close taps are counted by the ShieldAction extension; every appearance
        // of this screen is counted here, so swiping home and reopening the app counts too.
        let attempt = max(SharedStore.grassTouches() + 1, SharedStore.recordShieldView())
        // Vary the lines per app so repeated attempts don't feel canned.
        let salt = abs((targetName ?? "").hashValue % 97)
        let title = isAdult
            ? RoastEngine.adultShieldTitle(attempt: attempt, salt: salt)
            : RoastEngine.shieldTitle(persona: persona, salt: salt, attempt: attempt)
        let subtitle = isAdult
            ? RoastEngine.adultShieldSubtitle(attempt: attempt, salt: salt)
            : RoastEngine.shieldSubtitle(
                persona: persona,
                limitMinutes: SharedStore.dailyLimitMinutes,
                appName: targetName,
                attempt: attempt,
                salt: salt
            )
        let button = isAdult ? RoastEngine.adultShieldButton(attempt: attempt) : RoastEngine.shieldButton(attempt: attempt)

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
