import ManagedSettings
import ManagedSettingsUI
import UIKit

/// Customizes the system block screen shown over shielded apps and websites:
/// pitch-black background, red warning icon, persona roast headline,
/// and a "Close App & Touch Grass" primary button.
final class ShieldConfigurationExtension: ShieldConfigurationDataSource {

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        makeConfiguration(targetName: application.localizedDisplayName)
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        makeConfiguration(targetName: application.localizedDisplayName ?? category.localizedDisplayName)
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        makeConfiguration(targetName: webDomain.domain)
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        makeConfiguration(targetName: webDomain.domain ?? category.localizedDisplayName)
    }

    // MARK: - Builder

    private func makeConfiguration(targetName: String?) -> ShieldConfiguration {
        let persona = SharedStore.effectivePersona
        // Vary the headline per app so repeated attempts don't feel canned.
        let salt = abs((targetName ?? "").hashValue % 97)
        let title = RoastEngine.shieldTitle(persona: persona, salt: salt)
        let subtitle = RoastEngine.shieldSubtitle(
            persona: persona,
            limitMinutes: SharedStore.dailyLimitMinutes,
            appName: targetName
        )

        return ShieldConfiguration(
            // No blur: a blur over black renders as grey. The design calls for pure #000000.
            backgroundBlurStyle: nil,
            backgroundColor: Theme.UIColors.black,
            icon: warningIcon,
            title: ShieldConfiguration.Label(text: title, color: Theme.UIColors.bone),
            subtitle: ShieldConfiguration.Label(text: subtitle, color: Theme.UIColors.dim),
            primaryButtonLabel: ShieldConfiguration.Label(text: "Close App & Touch Grass", color: Theme.UIColors.bone),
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
