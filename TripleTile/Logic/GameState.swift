import Foundation

/// The whole observable game state, in one value. Engine pushes snapshots
/// onto its undo stack by copying this; tests compare it; views render it.
struct GameState: Equatable {
    var level: Int
    var board: Board
    var tray: Tray
    var score: Int
    var coins: Int
    var status: Status
    var powerUpsRemaining: [PowerUp: Int]
    var movesMade: Int
    /// Tiles set aside by Remove-Three (so they're visible but out of play).
    var sideHolder: [Tile]

    enum Status: Equatable { case playing, won, lost }

    static func initial(level: Int, board: Board, tray: Tray, freeUses: [PowerUp: Int]) -> GameState {
        GameState(
            level: level,
            board: board,
            tray: tray,
            score: 0,
            coins: 0,
            status: .playing,
            powerUpsRemaining: freeUses,
            movesMade: 0,
            sideHolder: []
        )
    }
}
