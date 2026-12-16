import SwiftUI

@main
struct TicTacToeApp: App {
    @StateObject private var model: GameModel

    init() {
        if ProcessInfo.processInfo.arguments.contains("-ui-testing") {
            let suite = "TicTacToeUITests"
            let defaults = UserDefaults(suiteName: suite) ?? .standard
            defaults.removePersistentDomain(forName: suite)
            _model = StateObject(wrappedValue: GameModel(defaults: defaults))
        } else {
            _model = StateObject(wrappedValue: GameModel())
        }
    }

    #if os(macOS)
    var body: some Scene {
        WindowGroup("Tic Tac Toe") {
            RootView()
                .environmentObject(model)
                .frame(minWidth: 820, minHeight: 640)
        }
        .defaultSize(width: 1120, height: 800)
        .windowResizability(.contentMinSize)
        .commands {
            GameCommands(model: model)
        }
    }
    #else
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
        }
    }
    #endif
}

#if os(macOS)
struct GameCommands: Commands {
    let model: GameModel

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Round") {
                model.newRound()
            }
            .keyboardShortcut("r", modifiers: .command)
        }
    }
}
#endif
