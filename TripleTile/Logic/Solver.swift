import Foundation

/// Verification solver. Multiple-of-3 icon counts make a board *completable*,
/// but layer occlusion + the limited tray can still soft-lock. The solver
/// proves a generated board is actually clearable within a node budget (§ spec 4).
///
/// Strategy: depth-first search over (remaining tile-id set × tray multiset)
/// states. The branch is biased to take tiles whose icon already has the most
/// copies in the tray — that's the cheapest path to an immediate match, and
/// makes the search cheap enough to run during generation.
struct Solver: Sendable {
    /// Maximum DFS nodes per attempt. The generator retries on failure, so a
    /// conservative budget here keeps generation fast.
    let nodeBudget: Int

    init(nodeBudget: Int = 12000) {
        // Bumped from 6000 → 12000 to handle the larger boards produced by the
        // raised difficulty caps (up to 240 tiles). Generation may take a few
        // extra ms at high N; UI lag isn't noticeable.
        self.nodeBudget = nodeBudget
    }

    func isSolvable(board: Board, trayCapacity: Int) -> Bool {
        var nodes = 0
        var visited: Set<StateKey> = []
        return search(
            board: board,
            tray: [],
            trayCapacity: trayCapacity,
            visited: &visited,
            nodes: &nodes
        )
    }

    // MARK: - DFS

    private struct StateKey: Hashable {
        let boardIds: Set<Int>
        let trayKey: [Int]   // sorted icon types — Tray order doesn't matter
    }

    private func search(
        board: Board,
        tray: [Int],
        trayCapacity: Int,
        visited: inout Set<StateKey>,
        nodes: inout Int
    ) -> Bool {
        if board.isEmpty { return true }
        nodes += 1
        if nodes > nodeBudget { return false }

        let key = StateKey(boardIds: Set(board.tiles.map(\.id)), trayKey: tray.sorted())
        if !visited.insert(key).inserted { return false }

        let collectible = board.collectibleIds()
        if collectible.isEmpty { return false }

        // Sort candidate tiles: prefer those whose iconType already has the
        // most copies in the tray. The first hit will resolve a match.
        var trayCounts: [Int: Int] = [:]
        for icon in tray { trayCounts[icon, default: 0] += 1 }
        let candidates = board.tiles
            .filter { collectible.contains($0.id) }
            .sorted { (a, b) in
                (trayCounts[a.iconType] ?? 0) > (trayCounts[b.iconType] ?? 0)
            }

        for tile in candidates {
            var nextTray = tray
            nextTray.append(tile.iconType)

            // Resolve match-3 atomically in the simulation.
            var c = trayCounts
            c[tile.iconType, default: 0] += 1
            if (c[tile.iconType] ?? 0) >= 3 {
                var taken = 0
                nextTray.removeAll { v in
                    if taken < 3 && v == tile.iconType { taken += 1; return true }
                    return false
                }
            }

            if nextTray.count > trayCapacity { continue }

            var nextBoard = board
            nextBoard.remove(id: tile.id)

            if search(
                board: nextBoard,
                tray: nextTray,
                trayCapacity: trayCapacity,
                visited: &visited,
                nodes: &nodes
            ) {
                return true
            }
        }
        return false
    }
}
