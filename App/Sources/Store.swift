import Foundation
import Observation
import StoreKit

/// StoreKit 2 subscription handling for Panchapakshi Pro.
@MainActor
@Observable
final class Store {
    #if PERSONAL_BUILD
    nonisolated static let isPersonalBuild = true
    #else
    nonisolated static let isPersonalBuild = false
    #endif

    private(set) var products: [Product] = []
    /// The personal (sideloaded) build has every Pro feature unlocked and never talks to the App Store.
    private(set) var isPro = Store.isPersonalBuild
    private(set) var isLoading = false
    var errorMessage: String?

    private var updatesTask: Task<Void, Never>?

    init() {
        if Store.isPersonalBuild { return }
        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refreshEntitlements()
            }
        }
        Task { [weak self] in
            await self?.loadProducts()
            await self?.refreshEntitlements()
        }
    }

    var yearly: Product? { products.first { $0.id == AppConfig.yearlyProductID } }
    var monthly: Product? { products.first { $0.id == AppConfig.monthlyProductID } }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            products = try await Product.products(for: AppConfig.productIDs)
        } catch {
            errorMessage = "Couldn't reach the App Store. Check your connection and try again."
        }
    }

    func refreshEntitlements() async {
        if Store.isPersonalBuild { isPro = true; return }
        var active = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, AppConfig.productIDs.contains(t.productID), t.revocationDate == nil {
                active = true
            }
        }
        isPro = active
    }

    /// Returns true when the purchase completed.
    func purchase(_ product: Product) async -> Bool {
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    await refreshEntitlements()
                    return true
                }
                errorMessage = "The purchase couldn't be verified."
                return false
            case .userCancelled, .pending:
                return false
            @unknown default:
                return false
            }
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func restore() async {
        do {
            try await AppStore.sync()
        } catch {
            errorMessage = "Restore didn't complete. Please try again."
        }
        await refreshEntitlements()
    }
}

extension Product {
    /// e.g. "7-day free trial" when the product has a free introductory offer.
    var trialText: String? {
        guard let offer = subscription?.introductoryOffer, offer.paymentMode == .freeTrial else { return nil }
        let p = offer.period
        switch p.unit {
        case .day: return p.value == 7 ? "1-week free trial" : "\(p.value)-day free trial"
        case .week: return "\(p.value)-week free trial"
        case .month: return "\(p.value)-month free trial"
        case .year: return "\(p.value)-year free trial"
        @unknown default: return "Free trial"
        }
    }

    var periodText: String {
        guard let period = subscription?.subscriptionPeriod else { return "" }
        switch period.unit {
        case .year: return "year"
        case .month: return period.value == 1 ? "month" : "\(period.value) months"
        case .week: return "week"
        case .day: return "\(period.value) days"
        @unknown default: return ""
        }
    }
}
