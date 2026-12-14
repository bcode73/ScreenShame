import ManagedSettings
import WidgetKit

/// Handles taps on the custom Shield's buttons.
/// "Close App & Touch Grass" closes the shielded app and bumps the daily grass counter.
final class ShieldActionExtension: ShieldActionDelegate {

    override func handle(action: ShieldAction, for application: ApplicationToken, completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(respond(to: action))
    }

    override func handle(action: ShieldAction, for webDomain: WebDomainToken, completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(respond(to: action))
    }

    override func handle(action: ShieldAction, for category: ActivityCategoryToken, completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(respond(to: action))
    }

    private func respond(to action: ShieldAction) -> ShieldActionResponse {
        switch action {
        case .primaryButtonPressed:
            SharedStore.recordGrassTouch()
            WidgetCenter.shared.reloadAllTimelines()
            return .close
        case .secondaryButtonPressed:
            return .defer
        @unknown default:
            return .close
        }
    }
}
