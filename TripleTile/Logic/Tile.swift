import Foundation
import CoreGraphics

/// One playable tile. `id` is a small Int so the solver's state-hashing is
/// fast (UUID hashing in tight DFS loops adds up). `iconType` is an index into
/// the icon catalog; rendering resolves it to a symbol + colour.
struct Tile: Identifiable, Equatable, Hashable {
    let id: Int
    var iconType: Int
    let position: CGPoint   // tile centre, in board-local coordinates
    let size: CGSize
    let layer: Int
    var state: TileState
}

/// Special-tile state. `normal` is the common case; the rest are the events
/// the generator can inject when `eventChance` > 0 (§ spec 6).
enum TileState: Equatable, Hashable {
    case normal
    /// Not collectible until the tile with `unlockedBy` is removed.
    case locked(unlockedBy: Int)
    /// Icon hidden until the tile becomes collectible (revealed in the view).
    case hidden
    /// Stubbed for future use — keep the enum exhaustive so adding the view
    /// layer for them later is a compile-time prompt.
    case frozen(tapsRemaining: Int)
    case bomb(movesRemaining: Int)
    case bonus
}

extension Tile {
    /// The tile's rect in board-local coordinates — used by the occlusion test.
    var rect: CGRect {
        CGRect(
            x: position.x - size.width / 2,
            y: position.y - size.height / 2,
            width: size.width,
            height: size.height
        )
    }
}
