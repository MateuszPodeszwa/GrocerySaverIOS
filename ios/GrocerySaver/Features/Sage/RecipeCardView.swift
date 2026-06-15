import SwiftUI
import SwiftData

/// In-chat recipe proposal: ingredient count, store split, and the savings of
/// buying across the cheapest stores vs. one shop. Mirrors `RecipeCard` in
/// `screen-sage.jsx`. Prices/routing come from `SageAssistantService`, so they
/// reflect the user's real history.
struct RecipeCardView: View {
    let theme: AppTheme
    let recipe: RecipeSuggestion
    let onAdd: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Query private var stores: [Store]
    @State private var added = false

    private var groups: [RecipeStoreGroup] { recipe.groupedByStore() }

    var body: some View {
        VStack(spacing: 0) {
            header
            storeSplit
            addButton
        }
        .frame(width: 280)
        .background(theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .gsCardShadow(theme)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(recipe.title) \(recipe.emoji)").font(.system(size: 16.5, weight: .heavy)).foregroundStyle(theme.label)
            Text("\(recipe.servingsLabel) · \(recipe.timeLabel)").font(.system(size: 12.5)).foregroundStyle(theme.secondary)
            HStack(spacing: 14) {
                stat("Ingredients", "\(recipe.ingredientCount)", theme.label)
                stat("Stores", "\(recipe.storeCount)", theme.label)
                stat("Cheapest total", Money.string(recipe.routedTotal), theme.accent)
            }
            .padding(.top, 12)
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.accentSoft)
    }

    private var storeSplit: some View {
        VStack(spacing: 10) {
            ForEach(groups) { group in
                HStack(spacing: 10) {
                    badge(for: group.storeID)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(storeName(group.storeID)).font(.system(size: 13.5, weight: .semibold)).foregroundStyle(theme.label)
                        Text("\(group.ingredients.count) items · cheapest here").font(.system(size: 11.5)).foregroundStyle(theme.secondary)
                    }
                    Spacer(minLength: 0)
                    Text(Money.string(group.subtotal)).font(.gsMono(13.5, weight: .bold)).foregroundStyle(theme.label)
                }
            }
            if recipe.splitSavings > 0.001 {
                (Text("💡 Buying all at one store would cost ")
                 + Text(Money.string(recipe.singleStoreCost)).foregroundColor(theme.down).bold()
                 + Text(" — splitting saves ")
                 + Text(Money.string(recipe.splitSavings)).foregroundColor(theme.accent).bold()
                 + Text("."))
                    .font(.system(size: 12)).foregroundStyle(theme.secondary)
                    .padding(.horizontal, 10).padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.fill)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .padding(.top, 2)
            }
        }
        .padding(.horizontal, 15).padding(.vertical, 12)
    }

    private var addButton: some View {
        GSButton(title: added ? "Added to list" : "Add \(recipe.ingredientCount) items to list",
                 icon: added ? .check : .cart,
                 variant: added ? .soft : .primary, size: .sm, fullWidth: true, theme: theme) {
            guard !added else { return }
            added = true
            onAdd()
        }
        .padding([.horizontal, .bottom], 15)
    }

    private func stat(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label).font(.system(size: 11)).foregroundStyle(theme.secondary)
            Text(value).font(.gsMono(16, weight: .heavy)).foregroundStyle(color)
        }
    }

    private func storeName(_ id: StoreID) -> String {
        stores.first { $0.id == id }?.name ?? "Best price"
    }

    @ViewBuilder
    private func badge(for id: StoreID) -> some View {
        if let store = stores.first(where: { $0.id == id }) {
            StoreBadgeView(store: store, size: 28, radius: 8)
        } else {
            StoreCodeBadge(theme: theme, storeID: id, code: storeName(id), size: 28)
        }
    }
}
