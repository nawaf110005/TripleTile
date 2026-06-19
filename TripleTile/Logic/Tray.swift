import Foundation

/// The bottom slot bar that holds picked tiles until they triple-match. Pure
/// value type — `add(_:)` returns the matched-out tiles so the view layer can
/// animate them, the engine can score them, and the solver can simulate
/// without side effects.
struct Tray: Equatable {
    var tiles: [Tile]
    let capacity: Int

    init(capacity: Int, tiles: [Tile] = []) {
        self.capacity = capacity
        self.tiles = tiles
    }

    var isEmpty: Bool { tiles.isEmpty }
    var isFull: Bool { tiles.count >= capacity }

    /// Add a tile and immediately resolve a 3-of-a-kind clear. Returns the
    /// matched tiles (empty if no match). The matched tiles are removed from
    /// the tray atomically — the player never sees a "4 in tray" intermediate.
    @discardableResult
    mutating func add(_ tile: Tile) -> [Tile] {
        // Insert the new tile *next to existing tiles of the same icon* so
        // matching pairs visually cluster — makes "I need one more of X"
        // immediately obvious. Falls back to append if it's a brand-new type.
        if let lastSameType = tiles.lastIndex(where: { $0.iconType == tile.iconType }) {
            tiles.insert(tile, at: lastSameType + 1)
        } else {
            tiles.append(tile)
        }

        var counts: [Int: Int] = [:]
        for t in tiles { counts[t.iconType, default: 0] += 1 }
        guard let matchType = counts.first(where: { $0.value >= 3 })?.key else {
            return []
        }

        // Pull the first three of `matchType`, preserve everything else
        // in its original order so the view's slot indexes stay stable for
        // animation.
        var taken = 0
        var matched: [Tile] = []
        var keep: [Tile] = []
        for t in tiles {
            if t.iconType == matchType && taken < 3 {
                matched.append(t)
                taken += 1
            } else {
                keep.append(t)
            }
        }
        tiles = keep
        return matched
    }

    /// True when the player has lost: tray is full AND no icon type appears
    /// 3+ times. (At full, no 3-count means no possible match.)
    var isLockedOut: Bool {
        guard isFull else { return false }
        var counts: [Int: Int] = [:]
        for t in tiles { counts[t.iconType, default: 0] += 1 }
        return counts.values.allSatisfy { $0 < 3 }
    }

    /// Remove the first `n` tiles — used by the Remove-Three power-up.
    mutating func removeFirst(_ n: Int) {
        let drop = min(n, tiles.count)
        tiles.removeFirst(drop)
    }

    /// Multiset of icon types currently in the tray, for solver state hashing.
    var iconCounts: [Int: Int] {
        var c: [Int: Int] = [:]
        for t in tiles { c[t.iconType, default: 0] += 1 }
        return c
    }
}
