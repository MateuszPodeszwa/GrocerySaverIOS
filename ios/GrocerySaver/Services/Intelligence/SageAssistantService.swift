import Foundation
import SwiftData
import CoreLocation
import FoundationModels

// MARK: - Public surface

/// Result of one Sage turn: a conversational reply and, when the user asked
/// about cooking, a fully priced/routed recipe ready to render and add to the list.
struct SageReplyResult {
    let text: String
    let recipe: RecipeSuggestion?
}

/// On-device conversational assistant ("Sage"). Wraps a Foundation Models
/// session that can call into `PriceIntelligenceService` (via a `Tool`) to
/// ground prices in the user's real receipt history.
protocol SageAssistantService {
    /// Whether Apple Intelligence is available on this device right now.
    var isAvailable: Bool { get }

    /// Generates Sage's next reply given the new `message` and prior `history`.
    /// - Parameter fallbackStoreID: store to route ingredients to when no price
    ///   history exists for them (typically the user's most-visited store).
    @MainActor
    func reply(
        to message: String,
        history: [ChatMessage],
        context: ModelContext,
        location: CLLocation?,
        fallbackStoreID: StoreID
    ) async throws -> SageReplyResult
}

// MARK: - Generable response schema

/// One model call yields both the chat reply and an optional recipe, so Sage
/// never has to round-trip twice to propose a meal.
@Generable
struct SageReply {
    @Guide(description: "Conversational reply to show the user, 1-3 friendly sentences.")
    var message: String

    @Guide(description: "A recipe to propose. Provide this ONLY if the user asked about cooking, meals, dinner ideas, or recipes. Omit entirely otherwise.")
    var recipe: RecipeResponse?
}

@Generable
struct RecipeResponse {
    @Guide(description: "Recipe title, e.g. 'Minestrone soup'.")
    var title: String

    @Guide(description: "A single emoji representing the dish.")
    var emoji: String

    @Guide(description: "Serving size, e.g. 'Serves 4'.")
    var servingsLabel: String

    @Guide(description: "Estimated cook time, e.g. '~35 min'.")
    var timeLabel: String

    @Guide(description: "Every ingredient needed, each as a separate grocery item to price and add to the shopping list.")
    var ingredients: [RecipeIngredientDraft]
}

@Generable
struct RecipeIngredientDraft {
    @Guide(description: "Product name as it would appear on a grocery shelf, e.g. 'Cannellini beans'.")
    var name: String

    @Guide(description: "Quantity needed, e.g. '2 ×', '500 g', '1 L'.")
    var quantityLabel: String

    @Guide(description: "Category, one of: Produce, Dairy, Meat, Bakery, Pantry, Household, Other.")
    var category: String

    @Guide(description: "Typical price in dollars for this quantity at a grocery store. Used only when the app has no real price history for this product.")
    var estimatedPrice: Double
}

// MARK: - Price-lookup tool

/// Lets the model ground ingredient prices in the user's actual receipt history
/// during generation. Reads through `PriceIntelligenceService`; never mutates state.
@MainActor
struct ProductPriceLookupTool: Tool {
    let name = "lookupGroceryPrice"
    let description = "Looks up the user's real recent price and the cheapest nearby store for a grocery product, when known. Use it to price recipe ingredients accurately."

    @Generable
    struct Arguments {
        @Guide(description: "Grocery product name to look up, e.g. 'Olive Oil 500ml'.")
        var productName: String
    }

    let priceService: PriceIntelligenceService
    let context: ModelContext
    let location: CLLocation?

    func call(arguments: Arguments) async throws -> String {
        guard let comparison = await priceService.comparison(for: arguments.productName, location: location, context: context),
              let cheapest = comparison.cheapestEntry else {
            return "No price history for \(arguments.productName)."
        }
        let yours = String(format: "%.2f", comparison.yourAveragePrice)
        let best = String(format: "%.2f", cheapest.price)
        return "\(arguments.productName): you usually pay $\(yours); cheapest is $\(best) at \(cheapest.storeName)."
    }
}

// MARK: - On-device implementation

struct OnDeviceSageAssistantService: SageAssistantService {
    /// Injected so the assistant can be tested with a stub price source (DIP).
    var priceService: PriceIntelligenceService = OnDevicePriceIntelligenceService()

    /// Number of prior turns replayed into the prompt for short-term memory.
    var historyWindow = 8

    enum SageError: Error { case modelUnavailable }

    var isAvailable: Bool {
        switch SystemLanguageModel.default.availability {
        case .available: return true
        case .unavailable: return false
        }
    }

    @MainActor
    func reply(
        to message: String,
        history: [ChatMessage],
        context: ModelContext,
        location: CLLocation?,
        fallbackStoreID: StoreID
    ) async throws -> SageReplyResult {
        guard isAvailable else { throw SageError.modelUnavailable }

        let tool = ProductPriceLookupTool(priceService: priceService, context: context, location: location)
        let session = LanguageModelSession(tools: [tool], instructions: Self.instructions)

        let response = try await session.respond(
            to: prompt(for: message, history: history),
            generating: SageReply.self
        )
        let reply = response.content

        let recipe: RecipeSuggestion?
        if let draft = reply.recipe {
            recipe = await RecipeBuilder(priceService: priceService)
                .build(from: draft, context: context, location: location, fallbackStoreID: fallbackStoreID)
        } else {
            recipe = nil
        }
        return SageReplyResult(text: reply.message, recipe: recipe)
    }

    // MARK: Prompt assembly

    private func prompt(for message: String, history: [ChatMessage]) -> String {
        let recent = history.suffix(historyWindow)
        guard !recent.isEmpty else { return message }
        let transcript = recent
            .map { "\($0.role == .user ? "User" : "Sage"): \($0.text)" }
            .joined(separator: "\n")
        return "Conversation so far:\n\(transcript)\n\nUser: \(message)"
    }

    private static let instructions = Instructions {
        """
        You are Sage, a warm, concise grocery-savings assistant inside an iOS app. \
        You help the user plan meals and shop cheaply across nearby stores.

        Keep replies to 1-3 sentences. When the user asks about meals, dinner, or \
        recipes, propose ONE recipe by filling in the recipe field with a complete \
        ingredient list — otherwise leave the recipe field empty and just chat.

        For each ingredient, call lookupGroceryPrice to use the user's real prices \
        when available; only estimate a price when the tool reports no history. \
        Prefer everyday, widely-available products. Never invent stores or prices \
        beyond what the tool returns.
        """
    }
}

// MARK: - Recipe pricing & routing

/// Turns a model-generated `RecipeResponse` into a priced, store-routed
/// `RecipeSuggestion`. Kept separate from the session orchestration so the
/// routing rules can evolve (and be unit-tested) independently (SRP).
private struct RecipeBuilder {
    let priceService: PriceIntelligenceService

    @MainActor
    func build(
        from response: RecipeResponse,
        context: ModelContext,
        location: CLLocation?,
        fallbackStoreID: StoreID
    ) async -> RecipeSuggestion {
        var ingredients: [RecipeIngredient] = []
        var singleStoreCost: Double = 0

        for draft in response.ingredients {
            if let comparison = await priceService.comparison(for: draft.name, location: location, context: context),
               let cheapest = comparison.cheapestEntry {
                // Routed price is the cheapest store; single-store baseline is
                // the user's usual price, so splitSavings reflects real gains.
                ingredients.append(RecipeIngredient(
                    name: draft.name,
                    quantityLabel: draft.quantityLabel,
                    normalizedProductName: draft.name,
                    category: draft.category,
                    estimatedPrice: cheapest.price,
                    assignedStoreID: cheapest.storeID
                ))
                singleStoreCost += comparison.yourAveragePrice
            } else {
                // No history: trust the model's estimate, route to the fallback
                // store, and contribute zero savings (baseline == routed price).
                ingredients.append(RecipeIngredient(
                    name: draft.name,
                    quantityLabel: draft.quantityLabel,
                    normalizedProductName: draft.name,
                    category: draft.category,
                    estimatedPrice: draft.estimatedPrice,
                    assignedStoreID: fallbackStoreID
                ))
                singleStoreCost += draft.estimatedPrice
            }
        }

        return RecipeSuggestion(
            title: response.title,
            emoji: response.emoji,
            servingsLabel: response.servingsLabel,
            timeLabel: response.timeLabel,
            ingredients: ingredients,
            singleStoreCost: singleStoreCost
        )
    }
}
