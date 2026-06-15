import SwiftUI
import SwiftData

@main
struct GrocerySaverApp: App {
    @State private var appEnvironment = AppEnvironment()
    @State private var appState = AppState()

    private let container = PersistenceController.shared.container

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appEnvironment)
                .environment(appEnvironment.theme)
                .environment(appState)
                .tint(appEnvironment.theme.theme.accent)
        }
        .modelContainer(container)
    }
}
