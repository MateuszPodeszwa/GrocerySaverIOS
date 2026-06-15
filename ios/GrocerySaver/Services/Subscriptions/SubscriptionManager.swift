import Foundation
import StoreKit
import Observation

/// Premium subscription products, matching `GrocerySaver.storekit` and the
/// App Store Connect configuration the user will create later.
enum PremiumProduct: String, CaseIterable {
    case monthly = "com.grocerysaver.app.premium.monthly"
    case yearly = "com.grocerysaver.app.premium.yearly"

    static var allIDs: [String] { allCases.map(\.rawValue) }
}

/// StoreKit 2 wrapper for the Premium subscription: loads products, runs
/// purchases, and keeps `isSubscribed` in sync with the user's entitlements
/// via the transaction listener. Nothing here is mocked — against the
/// `.storekit` test file in Xcode it drives the real StoreKit testing flow,
/// and against App Store Connect it works unchanged.
@MainActor
@Observable
final class SubscriptionManager {
    private(set) var products: [Product] = []
    private(set) var isSubscribed = false
    private(set) var isLoadingProducts = false
    private(set) var purchaseInFlight: PremiumProduct?

    /// Called whenever entitlement changes, so the app layer can persist it to
    /// `UserProfile.isPremium` without this type depending on SwiftData (DIP).
    var entitlementDidChange: ((Bool) -> Void)?

    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = listenForTransactions()
    }

    deinit { updatesTask?.cancel() }

    // MARK: Product catalog

    var monthly: Product? { product(.monthly) }
    var yearly: Product? { product(.yearly) }

    func product(_ id: PremiumProduct) -> Product? {
        products.first { $0.id == id.rawValue }
    }

    func loadProducts() async {
        guard products.isEmpty, !isLoadingProducts else { return }
        isLoadingProducts = true
        defer { isLoadingProducts = false }
        do {
            let loaded = try await Product.products(for: PremiumProduct.allIDs)
            // Keep a stable order: monthly first, then yearly.
            products = PremiumProduct.allCases.compactMap { wanted in
                loaded.first { $0.id == wanted.rawValue }
            }
        } catch {
            products = []
        }
        await refreshEntitlements()
    }

    // MARK: Purchasing

    enum PurchaseOutcome { case success, pending, cancelled }

    @discardableResult
    func purchase(_ id: PremiumProduct) async throws -> PurchaseOutcome {
        guard let product = product(id) else { return .cancelled }
        purchaseInFlight = id
        defer { purchaseInFlight = nil }

        let result = try await product.purchase()
        switch result {
        case let .success(verification):
            let transaction = try checkVerified(verification)
            await refreshEntitlements()
            await transaction.finish()
            return .success
        case .pending:
            return .pending
        case .userCancelled:
            return .cancelled
        @unknown default:
            return .cancelled
        }
    }

    /// Restores entitlements after a reinstall or on a new device.
    func restore() async throws {
        try await AppStore.sync()
        await refreshEntitlements()
    }

    // MARK: Entitlement state

    /// Recomputes `isSubscribed` from current entitlements and notifies the app.
    func refreshEntitlements() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            guard let transaction = try? checkVerified(result) else { continue }
            if PremiumProduct(rawValue: transaction.productID) != nil,
               transaction.revocationDate == nil,
               !transaction.isUpgraded {
                active = true
            }
        }
        setSubscribed(active)
    }

    private func setSubscribed(_ value: Bool) {
        guard value != isSubscribed else { return }
        isSubscribed = value
        entitlementDidChange?(value)
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task(priority: .background) { [weak self] in
            for await update in Transaction.updates {
                guard let self else { continue }
                if let transaction = try? self.checkVerified(update) {
                    await self.refreshEntitlements()
                    await transaction.finish()
                }
            }
        }
    }

    private nonisolated func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error): throw error
        case .verified(let safe): return safe
        }
    }
}
