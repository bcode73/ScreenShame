import AppIntents
import WidgetKit

/// The widget's shuffle button: shows a different roast without opening the app.
struct ShuffleRoastIntent: AppIntent {
    static let title: LocalizedStringResource = "New roast"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
        SharedStore.roastVariant += 1
        return .result()
    }
}
