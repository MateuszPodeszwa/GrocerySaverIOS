import Foundation
import SwiftData

/// Implements the user's data-rights (GDPR Art. 15 access/portability & Art. 17
/// erasure; CCPA right to know/delete): export everything the app holds about
/// the user as readable JSON, and delete it all locally.
///
/// Note: the community price pool is anonymous and unlinkable to a user by
/// design, so there is no user-scoped data to erase there — only local data and
/// the stored Apple credential are removed (documented in PRIVACY.md).
@MainActor
struct UserDataService {

    // MARK: Export (Art. 15 / portability)

    func exportJSON(context: ModelContext) throws -> Data {
        let snapshot = ExportSnapshot(
            exportedAt: .now,
            profile: (try? context.fetch(FetchDescriptor<UserProfile>()).first).map(ProfileExport.init),
            receipts: (try? context.fetch(FetchDescriptor<Receipt>()))?.map(ReceiptExport.init) ?? [],
            priceHistory: (try? context.fetch(FetchDescriptor<ProductPricePoint>()))?.map(PricePointExport.init) ?? [],
            shoppingList: (try? context.fetch(FetchDescriptor<ShoppingListItem>()))?.map(ShoppingItemExport.init) ?? []
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(snapshot)
    }

    /// Writes the export to a temporary file for `ShareLink`/the share sheet.
    func writeExportFile(context: ModelContext) throws -> URL {
        let data = try exportJSON(context: context)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("GrocerySaver-Data-Export.json")
        try data.write(to: url, options: .atomic)
        return url
    }

    // MARK: Erasure (Art. 17 / right to delete)

    /// Deletes all locally-stored user data. Call alongside `AuthenticationService.deleteCredential()`.
    func deleteAllLocalData(context: ModelContext) throws {
        try context.delete(model: ChatMessage.self)
        try context.delete(model: ShoppingListItem.self)
        try context.delete(model: ProductPricePoint.self)
        try context.delete(model: ReceiptLineItem.self)
        try context.delete(model: Receipt.self)
        try context.delete(model: UserBadge.self)
        try context.delete(model: UserProfile.self)
        try context.save()
    }
}

// MARK: - Codable export DTOs (decoupled from SwiftData models)

private struct ExportSnapshot: Encodable {
    let exportedAt: Date
    let profile: ProfileExport?
    let receipts: [ReceiptExport]
    let priceHistory: [PricePointExport]
    let shoppingList: [ShoppingItemExport]
}

private struct ProfileExport: Encodable {
    let displayName: String
    let email: String?
    let isPremium: Bool
    let level: Int
    let streakWeeks: Int
    let monthlySavingsGoal: Double
    let communitySharingConsent: Bool
    let analyticsConsent: Bool

    init(_ profile: UserProfile) {
        displayName = profile.displayName
        email = profile.email
        isPremium = profile.isPremium
        level = profile.level
        streakWeeks = profile.streakWeeks
        monthlySavingsGoal = profile.monthlySavingsGoal
        communitySharingConsent = profile.hasConsentedToCommunitySharing
        analyticsConsent = profile.analyticsConsentGranted
    }
}

private struct ReceiptExport: Encodable {
    let store: String
    let date: Date
    let location: String
    let subtotal, tax, total, estimatedSavings: Double
    let items: [LineExport]

    init(_ receipt: Receipt) {
        store = receipt.displayStoreName
        date = receipt.date
        location = receipt.locationLabel
        subtotal = receipt.subtotal
        tax = receipt.tax
        total = receipt.total
        estimatedSavings = receipt.estimatedSavings
        items = receipt.lines.map(LineExport.init)
    }
}

private struct LineExport: Encodable {
    let name, quantity, category: String
    let price: Double
    init(_ line: ReceiptLineItem) {
        name = line.name
        quantity = line.quantityLabel
        category = line.category
        price = line.price
    }
}

private struct PricePointExport: Encodable {
    let product, store: String
    let price: Double
    let date: Date
    init(_ point: ProductPricePoint) {
        product = point.productName
        store = point.storeNameRaw
        price = point.price
        date = point.date
    }
}

private struct ShoppingItemExport: Encodable {
    let name, quantity: String
    let estimatedPrice: Double
    let done: Bool
    init(_ item: ShoppingListItem) {
        name = item.name
        quantity = item.quantityLabel
        estimatedPrice = item.estimatedPrice
        done = item.isDone
    }
}
