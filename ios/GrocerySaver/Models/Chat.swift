import Foundation
import SwiftData

/// Who sent a message in the Sage conversation.
enum ChatRole: String, Codable {
    case user
    case assistant
}

/// A persisted message in the Sage conversation history.
@Model
final class ChatMessage {
    var id: UUID
    var role: ChatRole
    var text: String
    var createdAt: Date

    /// Present when this message should render a `RecipeCardView` alongside `text`.
    var recipe: RecipeSuggestion?

    init(
        id: UUID = UUID(),
        role: ChatRole,
        text: String,
        createdAt: Date = .now,
        recipe: RecipeSuggestion? = nil
    ) {
        self.id = id
        self.role = role
        self.text = text
        self.createdAt = createdAt
        self.recipe = recipe
    }
}

/// A recipe Sage proposed, with ingredients priced and routed across the
/// user's stores. Built by `SageAssistantService` from a Foundation Models
/// response plus `PriceIntelligenceService` lookups, then stored alongside
/// the chat message so the `RecipeCardView` can be re-rendered later.
struct RecipeSuggestion: Codable, Hashable {
    var title: String
    var emoji: String
    var servingsLabel: String
    var timeLabel: String
    var ingredients: [RecipeIngredient]
    /// Estimated cost if every ingredient were bought at a single store instead of split.
    var singleStoreCost: Double
}

/// One ingredient in a `RecipeSuggestion`, already matched to a normalized
/// product and routed to its cheapest store.
struct RecipeIngredient: Codable, Hashable, Identifiable {
    var id: String { normalizedProductName }
    var name: String
    var quantityLabel: String
    var normalizedProductName: String
    var category: String
    var estimatedPrice: Double
    var assignedStoreID: StoreID
}

/// Ingredients grouped by the store they're routed to, for the recipe card's store-split list.
struct RecipeStoreGroup: Identifiable {
    var id: StoreID { storeID }
    let storeID: StoreID
    var ingredients: [RecipeIngredient]
    var subtotal: Double { ingredients.reduce(0) { $0 + $1.estimatedPrice } }
}

extension RecipeSuggestion {
    var ingredientCount: Int { ingredients.count }
    var routedTotal: Double { ingredients.reduce(0) { $0 + $1.estimatedPrice } }
    var storeCount: Int { Set(ingredients.map(\.assignedStoreID)).count }
    var splitSavings: Double { max(0, singleStoreCost - routedTotal) }

    func groupedByStore() -> [RecipeStoreGroup] {
        Dictionary(grouping: ingredients, by: \.assignedStoreID)
            .map { RecipeStoreGroup(storeID: $0.key, ingredients: $0.value) }
            .sorted { $0.subtotal > $1.subtotal }
    }
}
