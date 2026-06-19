import Foundation
import Observation

/// The observable owner of `GameState`. Views never touch `Board` / `Tray`
/// directly — they call intents (`tap`, `use`, `nextLevel`). That keeps undo
/// bookkeeping + scoring + win/lose detection in one tested place.
@Observable
@MainActor
final class GameEngine {
    private(set) var state: GameState

    /// True while a level's board is being generated off-main. The view layer
    /// shows a loading screen during this window — without it, high-level
    /// generation (~3-5s on level 200+) feels like a freeze. The state's
    /// `level` is set immediately so the loading view can title itself; the
    /// rest of the board appears once generation completes.
    private(set) var isGenerating: Bool = false

    private let curve: DifficultyCurve
    private let generator: BoardGenerator
    private let storage: Persistence
    private var rng: SeededRNG

    /// Bounded undo stack so memory stays flat for long runs.
    private var history: [GameState] = []
    private static let historyCap = 10

    /// Bumped every time `startLevel` re-rolls a board, so retries of the
    /// same level number produce a fresh seed (otherwise the player would
    /// face the exact same trap they just lost to).
    private var attemptCounter: UInt64 = 0

    /// Free uses each level — anything above this is a rewarded-ad / coin
    /// hook (§ spec 7).
    static let defaultFreeUses: [PowerUp: Int] = [
        .undo: 3,
        .shuffle: 1,
        .removeThree: 1
    ]

    init(curve: DifficultyCurve = .loadFromBundle(),
         storage: Persistence = Persistence()) {
        self.curve = curve
        self.storage = storage
        self.generator = BoardGenerator(curve: curve, solver: Solver())
        self.rng = SeededRNG(seed: 1)
        // Stub out state, then seed it via newGame so the level/board/tray
        // are real values from the start.
        self.state = GameState(
            level: 1,
            board: Board(tiles: [], numLayers: 1, boardSize: BoardGenerator.boardSize),
            tray: Tray(capacity: 7),
            score: 0,
            coins: storage.coins,
            status: .playing,
            powerUpsRemaining: Self.defaultFreeUses,
            movesMade: 0,
            sideHolder: []
        )
        // Resume the journey at the last-attempted level — endless games
        // shouldn't punish a lose with "you're back at level 1".
        startLevel(storage.currentLevel)
    }

    // MARK: - Level lifecycle

    /// Restart the whole journey from level 1 (a "start over" — destructive).
    func restartJourney() {
        storage.currentLevel = 1
        state.coins = storage.coins
        startLevel(1)
    }

    /// Advance to the next level after a win.
    func nextLevel() {
        startLevel(state.level + 1)
    }

    /// Retry the level the player just lost. Same difficulty, fresh seed —
    /// so it's a new board (not the same one they just failed) but the same
    /// challenge tier.
    func retryCurrentLevel() {
        startLevel(state.level)
    }

    /// Jump straight to an arbitrary level. Used by the journey map so any
    /// node is tappable for testing; production builds may want to gate this
    /// behind a "level select unlocked" flag.
    func jumpToLevel(_ level: Int) {
        startLevel(max(1, level))
    }

    /// Continue the run after watching a rewarded ad: clear half the tray
    /// to give the player breathing room, restore status to playing. Doesn't
    /// touch `currentLevel` because the run is *continuing*, not retrying.
    func continueAfterAd() {
        guard state.status == .lost else { return }
        let drop = min(state.tray.tiles.count, max(3, state.tray.capacity / 2))
        // Tiles dropped this way are gone — they're not added to `sideHolder`
        // because the player effectively paid for them with the ad view.
        state.tray.removeFirst(drop)
        state.status = .playing
        Haptics.success()
    }

    private func startLevel(_ level: Int) {
        attemptCounter &+= 1
        // Seed: deterministic per (level, attempt) so retries get a fresh
        // board but anything reproducible from a given seed (debug, daily)
        // still works. `&*` and `&+` use overflow wraparound to stay valid.
        let seed = (UInt64(level) &* 1_000_003) &+ attemptCounter
        rng = SeededRNG(seed: seed)

        // Show the loading view immediately. The board is cleared so we don't
        // render the previous level behind the loader.
        isGenerating = true
        state = GameState(
            level: level,
            board: Board(tiles: [], numLayers: 1, boardSize: BoardGenerator.boardSize),
            tray: Tray(capacity: state.tray.capacity),
            score: state.score,
            coins: state.coins,
            status: .playing,
            powerUpsRemaining: Self.defaultFreeUses,
            movesMade: 0,
            sideHolder: []
        )
        history.removeAll()

        // Generate off-main so the UI never freezes — high-level boards can
        // take seconds to verify. The closure captures the generator value
        // type and a fresh RNG, so there's no shared mutable state.
        let gen = generator
        Task.detached(priority: .userInitiated) {
            var localRng = SeededRNG(seed: seed)
            let result = gen.generate(level: level, rng: &localRng)
            await self.applyGeneratedLevel(level: level, board: result.board, difficulty: result.difficulty)
        }
    }

    /// Switch back to the main actor and stitch the generated board into the
    /// observable state. Called once per `startLevel`.
    private func applyGeneratedLevel(level: Int, board: Board, difficulty: Difficulty) {
        state.board = board
        state.tray = Tray(capacity: difficulty.traySlots)
        state.powerUpsRemaining = Self.defaultFreeUses
        state.movesMade = 0
        state.sideHolder = []
        isGenerating = false

        // Save the journey progress on every level start so a relaunch
        // resumes here.
        storage.currentLevel = level
        if level > storage.bestLevel {
            storage.bestLevel = level
        }
    }

    // MARK: - Player intents

    /// Tap a tile to collect it. No-op if the tile is not collectible.
    func tap(tileId: Int) {
        guard state.status == .playing,
              let tile = state.board.tile(id: tileId),
              state.board.collectibleIds().contains(tileId)
        else { return }

        push(state)

        state.board.remove(id: tileId)
        let matched = state.tray.add(tile)
        state.movesMade += 1

        if !matched.isEmpty {
            // 10 base + small bonus per remaining tile (rewards efficient play).
            state.score += 10 + state.board.tiles.count / 4
            Haptics.pop()
            SoundFX.match()
        } else {
            Haptics.tick()
            SoundFX.tick()
        }

        evaluate()
    }

    /// Activate a power-up, decrementing its remaining count.
    func use(_ powerUp: PowerUp) {
        guard let remaining = state.powerUpsRemaining[powerUp], remaining > 0 else { return }
        state.powerUpsRemaining[powerUp] = remaining - 1
        switch powerUp {
        case .undo:        undo()
        case .shuffle:     shuffle()
        case .removeThree: removeThree()
        }
        evaluate()
    }

    // MARK: - Power-up effects

    private func undo() {
        guard let snap = history.popLast() else { return }
        state = snap
        Haptics.tick()
    }

    private func shuffle() {
        guard !state.board.tiles.isEmpty else { return }
        push(state)
        var types = state.board.tiles.map(\.iconType)
        types.shuffle(using: &rng)
        for i in state.board.tiles.indices {
            state.board.tiles[i].iconType = types[i]
        }
        Haptics.pop()
    }

    private func removeThree() {
        guard !state.tray.isEmpty else { return }
        push(state)
        let drop = min(3, state.tray.tiles.count)
        state.sideHolder.append(contentsOf: state.tray.tiles.prefix(drop))
        state.tray.removeFirst(drop)
        Haptics.pop()
    }

    // MARK: - Status check

    private func evaluate() {
        if state.board.isEmpty {
            state.status = .won
            state.coins += 5
            storage.coins = state.coins
            Haptics.success()
            SoundFX.win()
        } else if state.tray.isLockedOut {
            state.status = .lost
            Haptics.failure()
            SoundFX.lose()
        }
    }

    private func push(_ snap: GameState) {
        history.append(snap)
        if history.count > Self.historyCap { history.removeFirst() }
    }
}
