import SwiftUI

@main
struct TownSimulatorApp: App {
    @StateObject private var store = GameStore()
    @Environment(\.scenePhase) private var phase

    init() { GameStore.applyLanguage() }

    var body: some Scene {
        WindowGroup {
            Group {
                if store.game != nil {
                    GameView()
                } else {
                    MenuView()
                }
            }
            .environmentObject(store)
            .preferredColorScheme(.dark)
            .onChange(of: phase) { _, newPhase in
                if newPhase != .active { store.save() }
            }
        }
    }
}
