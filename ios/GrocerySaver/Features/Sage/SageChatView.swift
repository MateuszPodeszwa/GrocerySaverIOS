import SwiftUI
import SwiftData

/// Conversational assistant — the Sage tab. Persists the chat, calls the
/// on-device `SageAssistantService`, and renders proposed recipes as cards that
/// add a routed list. Mirrors `screen-sage.jsx`.
struct SageChatView: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppState.self) private var appState
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \ChatMessage.createdAt) private var messages: [ChatMessage]
    @Query private var receipts: [Receipt]
    @Query private var stores: [Store]

    @State private var input = ""
    @State private var isTyping = false

    private var theme: AppTheme { themeManager.theme }
    private let chips = ["🍲 Cook minestrone soup", "🥗 3 cheap dinners this week", "🛒 What's on sale?"]

    var body: some View {
        VStack(spacing: 0) {
            sageHeader
            messageList
            if messages.count <= 2 && !isTyping { suggestionChips }
            inputBar
        }
        .background(theme.bg.ignoresSafeArea())
        .onAppear(perform: seedIntroIfNeeded)
    }

    // MARK: Header

    private var sageHeader: some View {
        HStack(spacing: 11) {
            SageAvatar(size: 38)
            VStack(alignment: .leading, spacing: 2) {
                Text("Sage").font(.system(size: 17, weight: .bold)).foregroundStyle(theme.label)
                HStack(spacing: 4) {
                    Circle().fill(theme.accent).frame(width: 6, height: 6)
                    Text("AI grocery assistant").font(.system(size: 12, weight: .semibold)).foregroundStyle(theme.accent)
                }
            }
            Spacer()
            GSIcon(name: .sliders, size: 22).foregroundStyle(theme.secondary)
        }
        .padding(.horizontal, 18).padding(.bottom, 12)
        .frame(maxWidth: .infinity)
        .background(theme.glassTint)
        .gsSoftShadow(theme)
    }

    // MARK: Messages

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(messages) { message in
                        messageRow(message)
                            .id(message.id)
                    }
                    if isTyping {
                        TypingIndicator(theme: theme)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id("typing")
                    }
                }
                .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 8)
            }
            .scrollIndicators(.hidden)
            .onChange(of: messages.count) { _, _ in scrollToBottom(proxy) }
            .onChange(of: isTyping) { _, _ in scrollToBottom(proxy) }
        }
    }

    @ViewBuilder
    private func messageRow(_ message: ChatMessage) -> some View {
        if let recipe = message.recipe {
            HStack {
                RecipeCardView(theme: theme, recipe: recipe, onAdd: { addRecipe(recipe) })
                    .padding(.leading, 36)
                Spacer(minLength: 0)
            }
        } else if message.role == .user {
            HStack {
                Spacer(minLength: 40)
                Text(message.text)
                    .font(.system(size: 15)).foregroundStyle(.white)
                    .padding(.horizontal, 14).padding(.vertical, 11)
                    .background(LinearGradient(colors: [theme.accent, theme.accentDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(.rect(topLeadingRadius: 18, bottomLeadingRadius: 18, bottomTrailingRadius: 5, topTrailingRadius: 18))
                    .shadow(color: theme.accent.opacity(0.2), radius: 8, y: 4)
            }
        } else {
            HStack(alignment: .bottom, spacing: 8) {
                SageAvatar(size: 28)
                Text(message.text)
                    .font(.system(size: 15)).foregroundStyle(theme.label)
                    .padding(.horizontal, 14).padding(.vertical, 11)
                    .background(theme.card)
                    .clipShape(.rect(topLeadingRadius: 18, bottomLeadingRadius: 5, bottomTrailingRadius: 18, topTrailingRadius: 18))
                    .gsSoftShadow(theme)
                Spacer(minLength: 40)
            }
        }
    }

    // MARK: Suggestion chips

    private var suggestionChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(chips, id: \.self) { chip in
                    Button {
                        send(stripLeadingEmoji(chip))
                    } label: {
                        Text(chip)
                            .font(.system(size: 13.5, weight: .medium)).foregroundStyle(theme.label)
                            .padding(.horizontal, 13).padding(.vertical, 8)
                            .background(theme.card)
                            .overlay(Capsule().strokeBorder(theme.separator, lineWidth: 1))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 4)
        }
    }

    // MARK: Input

    private var inputBar: some View {
        HStack(spacing: 9) {
            HStack(spacing: 8) {
                TextField("Message Sage…", text: $input, axis: .vertical)
                    .font(.system(size: 16)).foregroundStyle(theme.label)
                    .lineLimit(1...4)
                    .padding(.leading, 16).padding(.vertical, 8)
                    .onSubmit { send(input) }
                Button {
                    send(input)
                } label: {
                    GSIcon(name: .send, size: 18).foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(canSend ? AnyShapeStyle(LinearGradient(colors: [theme.accent, theme.accentDeep], startPoint: .topLeading, endPoint: .bottomTrailing)) : AnyShapeStyle(theme.quaternary))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .disabled(!canSend)
                .padding(.trailing, 6).padding(.vertical, 5)
            }
            .background(theme.fill)
            .clipShape(RoundedRectangle(cornerRadius: 21, style: .continuous))
        }
        .padding(.horizontal, 14).padding(.top, 8).padding(.bottom, 90)
        .background(theme.bg)
    }

    private var canSend: Bool { !input.trimmingCharacters(in: .whitespaces).isEmpty && !isTyping }

    // MARK: Actions

    private func seedIntroIfNeeded() {
        guard messages.isEmpty else { return }
        let profile = try? modelContext.fetch(FetchDescriptor<UserProfile>()).first
        let name = profile?.displayName ?? "there"
        modelContext.insert(ChatMessage(role: .assistant,
            text: "Hi \(name) 👋 I'm Sage. Tell me what you'd like to cook and I'll build a shopping list routed to the cheapest stores near you."))
    }

    private func send(_ rawText: String) {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isTyping else { return }

        modelContext.insert(ChatMessage(role: .user, text: text))
        input = ""
        isTyping = true

        Task {
            defer { isTyping = false }
            guard env.sage.isAvailable else {
                modelContext.insert(ChatMessage(role: .assistant,
                    text: "I run on Apple Intelligence, which isn't switched on for this device yet. Turn it on in Settings and I'll be able to plan meals and price every ingredient for you."))
                return
            }
            do {
                let history = messages
                let result = try await env.sage.reply(
                    to: text, history: history, context: modelContext,
                    location: env.location.currentLocation, fallbackStoreID: fallbackStoreID
                )
                modelContext.insert(ChatMessage(role: .assistant, text: result.text, recipe: result.recipe))
            } catch {
                modelContext.insert(ChatMessage(role: .assistant,
                    text: "Sorry, I couldn't put that together just now. Mind trying again?"))
            }
        }
    }

    private func addRecipe(_ recipe: RecipeSuggestion) {
        let lookup = StoreLookup(stores)
        for ingredient in recipe.ingredients {
            modelContext.insert(ShoppingListItem(
                name: ingredient.name,
                quantityLabel: ingredient.quantityLabel,
                normalizedProductName: ingredient.normalizedProductName,
                category: ingredient.category,
                estimatedPrice: ingredient.estimatedPrice,
                assignedStore: lookup[ingredient.assignedStoreID],
                assignedStoreNameRaw: lookup[ingredient.assignedStoreID]?.name,
                addedBySage: true
            ))
        }
        appState.switchTo(.list)
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.25)) {
            if isTyping { proxy.scrollTo("typing", anchor: .bottom) }
            else { proxy.scrollTo(messages.last?.id, anchor: .bottom) }
        }
    }

    private func stripLeadingEmoji(_ text: String) -> String {
        // Chips are "emoji label" — drop the leading emoji + space.
        if let spaceIndex = text.firstIndex(of: " ") {
            return String(text[text.index(after: spaceIndex)...])
        }
        return text
    }

    private var fallbackStoreID: StoreID {
        let counts = receipts.compactMap { $0.store?.id }.reduce(into: [:]) { $0[$1, default: 0] += 1 }
        return counts.max { $0.value < $1.value }?.key ?? stores.first?.id ?? .fresh
    }
}

/// Sage's gradient sparkle avatar.
struct SageAvatar: View {
    var size: CGFloat = 34
    var body: some View {
        Circle()
            .fill(LinearGradient(colors: [Color(hex: "2BD16E"), Color(hex: "0C7C41")], startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: size, height: size)
            .overlay(GSIcon(name: .sparkles, size: size * 0.52).foregroundStyle(.white))
            .shadow(color: Color(hex: "0C7C41").opacity(0.4), radius: 5, y: 2)
    }
}

/// Three-dot "Sage is typing" bubble.
private struct TypingIndicator: View {
    let theme: AppTheme
    @State private var phase = 0.0
    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            SageAvatar(size: 28)
            HStack(spacing: 5) {
                ForEach(0..<3) { i in
                    Circle().fill(theme.tertiary).frame(width: 7, height: 7)
                        .opacity(phase == Double(i) ? 1 : 0.35)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .background(theme.card)
            .clipShape(.rect(topLeadingRadius: 18, bottomLeadingRadius: 5, bottomTrailingRadius: 18, topTrailingRadius: 18))
            .gsSoftShadow(theme)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.5).repeatForever()) { phase = 2 }
        }
    }
}
