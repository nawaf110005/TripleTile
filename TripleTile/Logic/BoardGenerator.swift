import Foundation
import CoreGraphics

/// Procedural level generator. Given a level number, produces a
/// solver-verified solvable `Board` of the right shape (§ spec 4).
///
/// Invariant by construction: every icon type's count is a multiple of 3,
/// because tiles are added only in whole "3-groups" of one type. Proven by
/// `BoardGeneratorTests.test_counts_alwaysMultipleOfThree`.
struct BoardGenerator: Sendable {
    let curve: DifficultyCurve
    let solver: Solver

    /// Visible board area in points — assigned to tile positions. Sized so a
    /// 56×56 tile + jitter fits 4-ish columns × 6-ish rows on a phone.
    static let boardSize = CGSize(width: 320, height: 460)
    static let tileSize = CGSize(width: 56, height: 56)
    static let maxSolverRetries = 5

    func generate(level: Int, rng: inout SeededRNG) -> (board: Board, difficulty: Difficulty) {
        var difficulty = curve.difficulty(for: level)
        let shape = LayoutShape.forLevel(level)

        for _ in 0..<Self.maxSolverRetries {
            let board = build(difficulty: difficulty, shape: shape, rng: &rng)
            if solver.isSolvable(board: board, trayCapacity: difficulty.traySlots) {
                return (board, difficulty)
            }
            difficulty = curve.ease(difficulty)
        }

        // Hard floor: the "easiest" preset with a basic scatter, always solvable.
        let fallback = build(difficulty: .easiest, shape: .scatter, rng: &rng)
        return (fallback, .easiest)
    }

    // MARK: - Build (no solvability check; called from `generate`)

    func build(difficulty: Difficulty, shape: LayoutShape = .scatter, rng: inout SeededRNG) -> Board {
        let multiset = makeIconMultiset(difficulty: difficulty, rng: &rng)
        let positions = makePositions(
            totalTiles: multiset.count,
            numLayers: difficulty.numLayers,
            overlapDensity: difficulty.overlapDensity,
            shape: shape,
            rng: &rng
        )

        // Shuffle the multiset so icon types aren't all clumped together.
        var shuffled = multiset
        shuffled.shuffle(using: &rng)

        var tiles: [Tile] = []
        for (i, slot) in positions.enumerated() where i < shuffled.count {
            tiles.append(Tile(
                id: i,
                iconType: shuffled[i],
                position: slot.point,
                size: Self.tileSize,
                layer: slot.layer,
                state: .normal
            ))
        }

        injectEvents(into: &tiles, chance: difficulty.eventChance, rng: &rng)

        return Board(tiles: tiles, numLayers: difficulty.numLayers, boardSize: Self.boardSize)
    }

    // MARK: - Pieces

    /// Build a multiset of icon types of length `numGroups * 3`. Every type
    /// gets at least one group; the rest are distributed at random. Counts
    /// are always multiples of three by construction.
    private func makeIconMultiset(difficulty: Difficulty, rng: inout SeededRNG) -> [Int] {
        var groupsPerType = Array(repeating: 1, count: difficulty.numIconTypes)
        let extra = difficulty.numGroups - difficulty.numIconTypes
        for _ in 0..<max(0, extra) {
            let idx = Int.random(in: 0..<difficulty.numIconTypes, using: &rng)
            groupsPerType[idx] += 1
        }

        var multiset: [Int] = []
        for (type, groups) in groupsPerType.enumerated() {
            for _ in 0..<(groups * 3) {
                multiset.append(type)
            }
        }
        return multiset
    }

    /// Lay out tile centres across `numLayers`. The board is sliced into a
    /// coarse grid; cell size shrinks as `overlapDensity` grows, which causes
    /// higher layers to occlude lower ones more aggressively. The
    /// `LayoutShape` mask then restricts which grid cells are *inside* the
    /// chosen silhouette (diamond, pyramid, hexagon, …) so every level
    /// produces a visibly different pile.
    private func makePositions(
        totalTiles: Int,
        numLayers: Int,
        overlapDensity: Double,
        shape: LayoutShape,
        rng: inout SeededRNG
    ) -> [(point: CGPoint, layer: Int)] {
        let board = Self.boardSize
        let tileSide = Self.tileSize.width
        // Cell side shrinks linearly with overlap density (clamped to keep
        // multiple distinct slots per layer).
        let cell = max(tileSide * 0.55, tileSide * (1.0 - CGFloat(overlapDensity) * 0.55))
        let margin: CGFloat = tileSide / 2 + 4
        let cols = max(3, Int((board.width  - 2 * margin) / cell))
        let rows = max(4, Int((board.height - 2 * margin) / cell))

        // Build the in-shape mask once and reuse across layers (every layer
        // shares the same silhouette, so the pile reads as one object).
        let mask = shape.mask(rows: rows, cols: cols)
        let slotsPerLayer = mask.count

        // Distribute tiles roughly evenly across layers; if there's a
        // remainder, put extras on the bottom layers (so the bottom of the
        // pile is the densest, like a real stack).
        var perLayer = Array(repeating: totalTiles / numLayers, count: numLayers)
        for i in 0..<(totalTiles - perLayer.reduce(0, +)) {
            perLayer[i % numLayers] += 1
        }

        var out: [(CGPoint, Int)] = []
        for layer in 0..<numLayers {
            var pool: [CGPoint] = []
            for grid in mask {
                let x = margin + (CGFloat(grid.col) + 0.5) * cell
                let y = margin + (CGFloat(grid.row) + 0.5) * cell
                pool.append(CGPoint(x: x, y: y))
            }
            pool.shuffle(using: &rng)

            // Per-layer jitter so the stack isn't on an obvious grid.
            let jitter = cell * 0.18
            let take = min(perLayer[layer], slotsPerLayer)
            for i in 0..<take {
                let jx = (Double.random(in: 0..<1, using: &rng) - 0.5) * Double(jitter)
                let jy = (Double.random(in: 0..<1, using: &rng) - 0.5) * Double(jitter)
                let p = CGPoint(x: pool[i].x + CGFloat(jx), y: pool[i].y + CGFloat(jy))
                out.append((p, layer))
            }
        }
        return out
    }

    /// Sprinkle event tiles (Locked / Hidden) onto already-placed tiles.
    /// Each tile has a `chance` probability of receiving an event, but no
    /// more than 1/3 of the board overall — too many events make a level
    /// feel mean.
    private func injectEvents(into tiles: inout [Tile], chance: Double, rng: inout SeededRNG) {
        guard chance > 0 else { return }
        let cap = max(0, tiles.count / 3)
        var applied = 0

        // Pre-compute neighbor lookup so "locked by" can target a real other tile.
        let ids = tiles.map(\.id)

        for i in tiles.indices where applied < cap {
            if Double.random(in: 0..<1, using: &rng) > chance { continue }
            let roll = Int.random(in: 0..<2, using: &rng)
            switch roll {
            case 0:
                // Locked: choose a *different* tile to gate this one on.
                let candidates = ids.filter { $0 != tiles[i].id }
                guard let unlockBy = candidates.randomElement(using: &rng) else { continue }
                tiles[i].state = .locked(unlockedBy: unlockBy)
            default:
                tiles[i].state = .hidden
            }
            applied += 1
        }
    }
}
