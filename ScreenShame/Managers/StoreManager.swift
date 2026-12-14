import Foundation
import Observation
import StoreKit
import WidgetKit

/// StoreKit 2 manager for the single non-consumable "Lifetime Shame" unlock.
@MainActor
@Observable
final class StoreManager {
    static let lifetimeProductID = "com.screenshame.lifetime"

    enum PurchaseState: Equatable {
        case idle
        case purchasing
        case restoring
        case pending
        case failed(String)
    }

    private(set) var product: Product?
    private(set) var isPremium: Bool
    private(set) var purchaseState: PurchaseState = .idle
    private(set) var isLoadingProducts = false

    @ObservationIgnored private var updatesTask: Task<Void, Never>?

    /// The App Store's local price ("$3.99", "£3.99", "₦1,500"). `nil` until the product loads,
    /// so nobody sees a dollar price that isn't theirs.
    var displayPrice: String? {
        #if DEBUG
        if let price = Self.screenshotPrice { return price }
        #endif
        return product?.displayPrice
    }

    #if DEBUG
    /// Screenshot builds only (Screenshots/): show this price and leave StoreKit alone, since
    /// the CI Simulator has no App Store account. Never set in the shipping app.
    static var screenshotPrice: String?
    #endif

    var unlockTitle: String {
        displayPrice.map { "Unlock Lifetime Shame for \($0)" } ?? "Unlock Lifetime Shame"
    }

    var isBusy: Bool {
        purchaseState == .purchasing || purchaseState == .restoring
    }

    init() {
        isPremium = SharedStore.isPremium
        #if DEBUG
        if Self.screenshotPrice != nil { return }
        #endif
        updatesTask = listenForTransactions()
        Task {
            await loadProducts()
            await refreshEntitlements()
        }
    }

    // MARK: - Products

    func loadProducts() async {
        guard product == nil, !isLoadingProducts else { return }
        isLoadingProducts = true
        defer { isLoadingProducts = false }
        do {
            product = try await Product.products(for: [Self.lifetimeProductID]).first
        } catch {
            // Product stays nil; the paywall shows the fallback price and retries on purchase.
        }
    }

    // MARK: - Purchase

    /// Returns `true` when the user now owns the unlock.
    @discardableResult
    func purchase() async -> Bool {
        if product == nil { await loadProducts() }
        guard let product else {
            purchaseState = .failed("The App Store is unreachable. Check your connection and try again.")
            return false
        }

        purchaseState = .purchasing
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await transaction.finish()
                await refreshEntitlements()
                purchaseState = .idle
                if isPremium { ReviewPrompter.askAfterPurchase() }
                return isPremium
            case .pending:
                purchaseState = .pending
                return false
            case .userCancelled:
                purchaseState = .idle
                return false
            @unknown default:
                purchaseState = .idle
                return false
            }
        } catch {
            purchaseState = .failed(error.localizedDescription)
            return false
        }
    }

    // MARK: - Restore

    /// Required by App Review. Syncs with the App Store and re-reads entitlements.
    @discardableResult
    func restorePurchases() async -> Bool {
        purchaseState = .restoring
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            purchaseState = isPremium
                ? .idle
                : .failed("No previous purchase found for this Apple ID.")
        } catch {
            purchaseState = .failed(error.localizedDescription)
        }
        return isPremium
    }

    func clearError() {
        if case .failed = purchaseState { purchaseState = .idle }
    }

    // MARK: - Entitlements

    func refreshEntitlements() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if transaction.productID == Self.lifetimeProductID, transaction.revocationDate == nil {
                owned = true
            }
        }
        setPremium(owned)
    }

    private func setPremium(_ value: Bool) {
        let changed = value != SharedStore.isPremium
        isPremium = value
        SharedStore.isPremium = value
        // An Ask to Buy approval arrives through Transaction.updates, long after purchase() returned.
        if value, purchaseState == .pending { purchaseState = .idle }
        if changed {
            WidgetCenter.shared.reloadAllTimelines()
        }
        if !value {
            // Live blocking is a premium feature: take shields down if the purchase was revoked.
            ScreenTimeManager.tearDownBlockingIfNeeded()
        }
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                }
                await self?.refreshEntitlements()
            }
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let value): return value
        case .unverified(_, let error): throw error
        }
    }
}
