import Foundation
import CoreGraphics

/// The set of tiles for one level. Pure value type — every mutation returns
/// (or applies to) a fresh state, so the solver can branch without aliasing
/// concerns and SwiftUI animates between adjacent states.
struct Board: Equatable {
    var tiles: [Tile]
    let numLayers: Int
    let boardSize: CGSize

    /// A tile is considered occluded when any tile on a *strictly higher*
    /// layer overlaps its rect by more than this fraction (§ spec 1).
    static let occlusionThreshold: Double = 0.15

    func tile(id: Int) -> Tile? { tiles.first { $0.id == id } }

    var isEmpty: Bool { tiles.isEmpty }

    /// IDs of tiles that the player may currently tap. A tile is collectible
    /// iff (1) not occluded by a higher-layer tile beyond the threshold AND
    /// (2) not locked. Recomputed on every render to stay honest after
    /// removals.
    func collectibleIds(threshold: Double = Board.occlusionThreshold) -> Set<Int> {
        // Pre-bucket tiles by layer so the occlusion check skips obviously
        // irrelevant comparisons; for small boards this is overkill, but it
        // matters when the solver hits hundreds of generated states per ms.
        var byLayer: [Int: [Tile]] = [:]
        for t in tiles { byLayer[t.layer, default: []].append(t) }

        var result: Set<Int> = []
        for t in tiles {
            if case .locked = t.state { continue }
            if isOccluded(t, byLayer: byLayer, threshold: threshold) { continue }
            result.insert(t.id)
        }
        return result
    }

    /// Cumulative-coverage occlusion: a tile is occluded when the *union* of
    /// every higher-layer tile's overlap with this one exceeds the threshold.
    /// The old single-tile check was wrong — two upper tiles each covering 10%
    /// would leave the bottom still tappable when 20% of its surface was hidden.
    /// Sampled on an 8×8 sub-grid; that's accurate enough for play and fast
    /// enough to run on every render (sub-millisecond for a typical board).
    private func isOccluded(_ tile: Tile, byLayer: [Int: [Tile]], threshold: Double) -> Bool {
        let baseRect = tile.rect
        guard baseRect.width > 0, baseRect.height > 0 else { return false }

        var upperRects: [CGRect] = []
        for layer in (tile.layer + 1)..<(numLayers + 1) {
            guard let tilesAtLayer = byLayer[layer] else { continue }
            for other in tilesAtLayer {
                let inter = baseRect.intersection(other.rect)
                if !inter.isNull { upperRects.append(inter) }
            }
        }
        if upperRects.isEmpty { return false }

        let gridN = 8
        let cellW = baseRect.width / CGFloat(gridN)
        let cellH = baseRect.height / CGFloat(gridN)
        var covered = 0
        for r in 0..<gridN {
            for c in 0..<gridN {
                let px = baseRect.minX + (CGFloat(c) + 0.5) * cellW
                let py = baseRect.minY + (CGFloat(r) + 0.5) * cellH
                let point = CGPoint(x: px, y: py)
                if upperRects.contains(where: { $0.contains(point) }) {
                    covered += 1
                }
            }
        }
        return Double(covered) / Double(gridN * gridN) > threshold
    }

    /// Remove a tile by id. Also clears any `.locked(unlockedBy: id)`
    /// dependencies — those tiles become `.normal` again. Mirrors the
    /// "clearing a related tile unlocks me" behaviour from § spec 6.
    mutating func remove(id: Int) {
        tiles.removeAll { $0.id == id }
        for i in tiles.indices {
            if case .locked(let by) = tiles[i].state, by == id {
                tiles[i].state = .normal
            }
        }
    }

    /// Returns counts of each iconType remaining — used by tests and the
    /// "what would taking this tile do" heuristic in the solver.
    var iconCounts: [Int: Int] {
        var c: [Int: Int] = [:]
        for t in tiles { c[t.iconType, default: 0] += 1 }
        return c
    }
}
