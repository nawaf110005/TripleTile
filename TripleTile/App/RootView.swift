import SwiftUI

/// Top-level navigator. Three screens, in order:
///   1. **Landing** — branded entry, single Continue button.
///   2. **Stations** — milestone climb showing journey progress.
///   3. **Game** — the actual play surface.
///
/// The engine is shared across all three so the player's journey persists
/// whether they back out to home or jump straight to play.
struct RootView: View {
    @Environment(GameEngine.self) private var engine
    @State private var screen: Screen = .landing

    enum Screen: Hashable { case landing, stations, game }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            switch screen {
            case .landing:
                LandingView(onContinue: { screen = .stations })
                    .transition(.opacity)
            case .stations:
                HomeView(onPlay: enterGame)
                    .transition(.opacity)
            case .game:
                GameScreen(onHome: leaveGame)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.28), value: screen)
    }

    private func enterGame() {
        // If the engine is sitting on a dead state (.won/.lost from a previous
        // session), kick off a fresh attempt at the current level rather than
        // dropping the player straight into the Game Over modal.
        if engine.state.status != .playing {
            engine.retryCurrentLevel()
        }
        screen = .game
    }

    private func leaveGame() {
        // Game → back to Stations (not all the way to Landing — that would
        // feel like a full app restart).
        screen = .stations
    }
}

/// The actual game UI: HUD, board, tray, and the win/lose overlays.
struct GameScreen: View {
    @Environment(GameEngine.self) private var engine
    var onHome: () -> Void

    var body: some View {
        ZStack {
            // World-themed gradient: Forest, Ocean, Volcano, … each level
            // range gets its own palette. See `Game/Worlds.swift`.
            Worlds.gradient(for: engine.state.level).ignoresSafeArea()

            VStack(spacing: 14) {
                topBar
                HUDView()
                Spacer(minLength: 0)
                BoardView()
                Spacer(minLength: 0)
                TrayView()
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, 10)

            if engine.isGenerating {
                // Show loader above everything — generation can take seconds
                // at very high levels, and the empty board behind it would
                // otherwise look like a crash.
                Color.black.opacity(0.45).ignoresSafeArea()
                GeneratingView(level: engine.state.level)
                    .transition(.opacity)
            } else {
                switch engine.state.status {
                case .playing:
                    EmptyView()
                case .won:
                    Color.black.opacity(0.35).ignoresSafeArea()
                    LevelClearedView()
                        .transition(.scale.combined(with: .opacity))
                case .lost:
                    Color.black.opacity(0.45).ignoresSafeArea()
                    GameOverView(onHome: onHome)
                        .transition(.opacity)
                }
            }
        }
        .animation(.spring(response: 0.32, dampingFraction: 0.82), value: engine.state.status)
        .animation(.easeInOut(duration: 0.2), value: engine.isGenerating)
    }

    /// Back-to-stations chevron so a paused game doesn't feel like a trap.
    private var topBar: some View {
        HStack {
            Button(action: onHome) {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(Theme.inkSoft)
            }
            .buttonStyle(.plain)
            Spacer()
        }
    }
}
