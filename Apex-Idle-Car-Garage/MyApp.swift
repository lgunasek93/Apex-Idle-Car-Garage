import SwiftUI

@main struct MyApp: App {
    @State private var game = GameState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(game)
        }
    }
}
