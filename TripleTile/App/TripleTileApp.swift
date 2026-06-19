import SwiftUI

@main
struct TripleTileApp: App {
    @State private var engine = GameEngine()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(engine)
        }
    }
}
