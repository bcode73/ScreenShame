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
            purchaseState = .failed(Self.describe(error))
            return false
        }
    }

    /// StoreKit's own wording, except for the cryptic one it gives when its service on the
    /// phone stops answering ("Couldn't communicate with a helper application.").
    private static func describe(_ error: Error) -> String {
        let nsError = error as NSError
        if nsError.domain == NSCocoaErrorDomain,
           nsError.code == NSXPCConnectionInterrupted || nsError.code == NSXPCConnectionInvalid {
            return "The App Store didn't respond. Try again in a minute, or restart your iPhone."
        }
        return error.localizedDescription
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
            purchaseState = .failed(Self.describe(error))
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
        if owned || !isPremium {
            setPremium(owned)
            return
        }
        // An owner came back empty-handed. StoreKit does that when its service on the phone
        // stops answering, and downgrading then would show a paying user the paywall and take
        // their blocker and filter down with no cooldown. Only downgrade on real evidence.
        if await lifetimeIsGone() {
            setPremium(false)
        }
    }

    /// True only when the App Store vouches that this Apple ID doesn't own the unlock:
    /// it was refunded or revoked, or StoreKit is answering and has no purchase at all.
    private func lifetimeIsGone() async -> Bool {
        if let latest = await Transaction.latest(for: Self.lifetimeProductID),
           case .verified(let transaction) = latest {
            return transaction.revocationDate != nil
        }
        // No purchase on record. Believe it only if StoreKit can vouch for this install;
        // if it can't be reached either, keep the unlock and check again next time.
        do {
            _ = try await AppTransaction.shared
            return true
        } catch {
            return false
        }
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
