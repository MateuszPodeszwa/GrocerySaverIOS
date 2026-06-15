import Foundation
import SwiftData

/// Owns the app's `ModelContainer` and seeds it with `SampleData` on first launch.
@MainActor
final class PersistenceController {
    static let shared = PersistenceController()
    static let preview = PersistenceController(inMemory: true)

    static let schema = Schema([
        Store.self,
        Receipt.self,
        ReceiptLineItem.self,
        ProductPricePoint.self,
        ShoppingListItem.self,
        ChatMessage.self,
        UserProfile.self,
        UserBadge.self,
    ])

    let container: ModelContainer

    private init(inMemory: Bool = false) {
        let configuration = ModelConfiguration(schema: Self.schema, isStoredInMemoryOnly: inMemory)
        do {
            container = try ModelContainer(for: Self.schema, configurations: [configuration])
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
        seedIfNeeded()
    }

    /// Inserts `SampleData` the first time the app runs (when no `UserProfile` exists yet).
    private func seedIfNeeded() {
        let context = container.mainContext
        let profileCount = (try? context.fetchCount(FetchDescriptor<UserProfile>())) ?? 0
        guard profileCount == 0 else { return }
        SampleData.populate(context)
        try? context.save()
    }

    /// Fetches the singleton `UserProfile`, creating one if it's somehow missing
    /// (e.g. an in-memory preview container that skipped seeding).
    func currentProfile() -> UserProfile {
        let context = container.mainContext
        if let existing = try? context.fetch(FetchDescriptor<UserProfile>()).first {
            return existing
        }
        let profile = UserProfile()
        context.insert(profile)
        try? context.save()
        return profile
    }
}
