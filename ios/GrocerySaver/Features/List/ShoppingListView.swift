import SwiftUI
import SwiftData

/// Routed shopping list — the List tab. Items (often added by Sage) are grouped
/// by the cheapest store, with a one-store alternative. Mirrors `screen-list.jsx`.
struct ShoppingListView: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \ShoppingListItem.createdAt) private var items: [ShoppingListItem]
    @Query private var stores: [Store]

    @State private var mode: ShoppingListRoutingMode = .cheapest
    @State private var route: RouteResult = .empty

    private var theme: AppTheme { themeManager.theme }
    private var pickedCount: Int { items.filter(\.isDone).count }
    private var justAddedBySage: Bool { items.contains { $0.addedBySage && !$0.isDone } }

    var body: some View {
        NavigationStack {
            ScreenScroll(theme: theme, gradient: true) {
                header
                if items.isEmpty {
                    EmptyStateView(theme: theme, icon: .cart,
                                   title: "Your list is empty",
                                   message: "Ask Sage to plan a meal, or add a product from any price comparison.")
                        .padding(.top, 40)
                } else {
                    if justAddedBySage { sageBanner }
                    summaryCard
                    routingMode
                    ForEach(route.groups) { group in
                        storeGroup(group)
                    }
                    GSButton(title: "Optimize route across stores", icon: .route, variant: .fill, fullWidth: true, theme: theme) {}
                        .padding(.top, 18)
                }
            }
        }
        .task(id: routingKey) { await recompute() }
    }

    private var routingKey: String {
        "\(mode.rawValue)-\(items.count)-\(items.reduce(0) { $0 + ($1.isDone ? 1 : 0) })"
    }

    // MARK: Header

    private var header: some View {
        HStack {
            Text("Shopping list").font(.system(size: 30, weight: .heavy)).tracking(-0.7).foregroundStyle(theme.label)
            Spacer()
            GSIconButton(theme: theme, icon: .plus) {}
        }
        .padding(.top, 6).padding(.bottom, 14)
    }

    private var sageBanner: some View {
        HStack(spacing: 9) {
            GSIcon(name: .sparkles, size: 18).foregroundStyle(theme.accent)
            Text("Just added by Sage — routed to the cheapest stores")
                .font(.system(size: 13.5, weight: .semibold)).foregroundStyle(theme.accentText)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
        .background(theme.accentSoft)
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .padding(.bottom, 14)
    }

    // MARK: Summary

    private var summaryCard: some View {
        GSCard(theme: theme, padding: 18) {
            VStack(spacing: 16) {
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Cheapest total · \(items.count) items").font(.system(size: 13, weight: .semibold)).foregroundStyle(theme.secondary)
                        Text(Money.string(route.cheapestTotal)).font(.gsMono(34, weight: .heavy)).tracking(-1).foregroundStyle(theme.label)
                    }
                    Spacer()
                    if route.savings > 0.001 {
                        VStack(alignment: .trailing, spacing: 4) {
                            Text(Money.string(route.singleStoreTotal)).font(.gsMono(13)).strikethrough().foregroundStyle(theme.tertiary)
                            HStack(spacing: 4) {
                                GSIcon(name: .trendDown, size: 13, weight: .bold).foregroundStyle(theme.accent)
                                Text("save \(Money.string(route.savings))").font(.gsMono(12.5, weight: .heavy)).foregroundStyle(theme.accentText)
                            }
                            .padding(.horizontal, 9).padding(.vertical, 4)
                            .background(theme.accentSoft).clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        }
                    }
                }
                VStack(spacing: 7) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(theme.fill)
                            Capsule().fill(theme.accent)
                                .frame(width: geo.size.width * (items.isEmpty ? 0 : Double(pickedCount) / Double(items.count)))
                                .animation(.easeOut(duration: 0.3), value: pickedCount)
                        }
                    }
                    .frame(height: 8)
                    HStack {
                        Text("\(pickedCount) of \(items.count) picked up").font(.system(size: 12.5)).foregroundStyle(theme.secondary)
                        Spacer()
                    }
                }
            }
        }
        .padding(.bottom, 14)
    }

    // MARK: Routing mode

    private var routingMode: some View {
        VStack(alignment: .leading, spacing: 8) {
            GSSegmented(
                options: [
                    .init(id: ShoppingListRoutingMode.cheapest.rawValue, label: "Cheapest · \(route.groups.count) stops"),
                    .init(id: ShoppingListRoutingMode.singleStore.rawValue, label: "One store"),
                ],
                selection: Binding(get: { mode.rawValue }, set: { mode = ShoppingListRoutingMode(rawValue: $0) ?? .cheapest }),
                theme: theme
            )
            if mode == .singleStore, route.savings > 0.001 {
                HStack(spacing: 5) {
                    GSIcon(name: .warning, size: 13).foregroundStyle(theme.warn)
                    Text("Costs \(Money.string(route.savings)) more, but saves trips").font(.system(size: 12.5)).foregroundStyle(theme.warn)
                }
                .padding(.leading, 4)
            }
        }
        .padding(.bottom, 18)
    }

    // MARK: Store group

    private func storeGroup(_ group: RoutedGroup) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 11) {
                groupBadge(group)
                VStack(alignment: .leading, spacing: 2) {
                    Text(group.storeName).font(.system(size: 16, weight: .bold)).foregroundStyle(theme.label)
                    HStack(spacing: 4) {
                        GSIcon(name: .location, size: 12).foregroundStyle(theme.secondary)
                        Text("\(group.area ?? "Nearby") · \(group.items.count) items").font(.system(size: 12)).foregroundStyle(theme.secondary)
                    }
                }
                Spacer(minLength: 0)
                Text(Money.string(group.subtotal)).font(.gsMono(15, weight: .heavy)).foregroundStyle(theme.label)
            }
            .padding(.horizontal, 4)

            GSCard(theme: theme, padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(group.items.enumerated()), id: \.element.id) { index, routed in
                        itemRow(routed)
                        if index < group.items.count - 1 {
                            Divider().background(theme.separator).padding(.leading, 52)
                        }
                    }
                }
            }
        }
        .padding(.bottom, 16)
    }

    private func itemRow(_ routed: RoutedItem) -> some View {
        let item = routed.item
        return Button {
            item.isDone.toggle()
        } label: {
            HStack(spacing: 13) {
                ZStack {
                    Circle()
                        .strokeBorder(item.isDone ? Color.clear : theme.quaternary, lineWidth: 2)
                        .background(Circle().fill(item.isDone ? theme.accent : .clear))
                        .frame(width: 24, height: 24)
                    if item.isDone { GSIcon(name: .check, size: 15, weight: .heavy).foregroundStyle(.white) }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name)
                        .font(.system(size: 15.5, weight: .semibold))
                        .foregroundStyle(item.isDone ? theme.tertiary : theme.label)
                        .strikethrough(item.isDone)
                    Text(item.quantityLabel).font(.system(size: 12)).foregroundStyle(theme.tertiary)
                }
                Spacer(minLength: 0)
                Text(Money.string(routed.price))
                    .font(.gsMono(15, weight: .bold))
                    .foregroundStyle(item.isDone ? theme.tertiary : theme.label)
            }
            .padding(.horizontal, 15).padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func groupBadge(_ group: RoutedGroup) -> some View {
        if let store = stores.first(where: { $0.id == group.storeID }) {
            StoreBadgeView(store: store, size: 34, radius: 10)
        } else {
            StoreCodeBadge(theme: theme, storeID: group.storeID, code: group.storeName, size: 34)
        }
    }

    private func recompute() async {
        let router = ShoppingListRouter(priceService: env.priceService)
        route = await router.route(items: items, mode: mode, location: env.location.currentLocation, stores: stores, context: modelContext)
    }
}
