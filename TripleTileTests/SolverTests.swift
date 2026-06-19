import XCTest
@testable import TripleTile

/// Solver correctness on hand-crafted boards. The generator tests cover the
/// "real world" usage; these prove the solver is correct on minimal cases.
final class SolverTests: XCTestCase {

    private func tile(_ id: Int, type: Int, x: CGFloat, y: CGFloat, layer: Int = 0) -> Tile {
        Tile(id: id, iconType: type,
             position: CGPoint(x: x, y: y),
             size: CGSize(width: 56, height: 56),
             layer: layer,
             state: .normal)
    }

    func test_emptyBoard_isTriviallySolvable() {
        let board = Board(tiles: [], numLayers: 1, boardSize: .init(width: 100, height: 100))
        XCTAssertTrue(Solver().isSolvable(board: board, trayCapacity: 7))
    }

    func test_threeOfAKind_isSolvable() {
        // 3 tiles, none overlapping → one match → board empty.
        let board = Board(
            tiles: [
                tile(0, type: 0, x: 30, y: 30),
                tile(1, type: 0, x: 100, y: 30),
                tile(2, type: 0, x: 170, y: 30)
            ],
            numLayers: 1, boardSize: .init(width: 300, height: 100))
        XCTAssertTrue(Solver().isSolvable(board: board, trayCapacity: 7))
    }

    func test_twoSets_inSeparateLayers_isSolvable() {
        // Bottom layer has 3 of type 0; top layer has 3 of type 1, fully on
        // top of the type-0 tiles. Player must clear top first.
        let board = Board(
            tiles: [
                tile(0, type: 0, x: 30,  y: 30, layer: 0),
                tile(1, type: 0, x: 100, y: 30, layer: 0),
                tile(2, type: 0, x: 170, y: 30, layer: 0),
                tile(3, type: 1, x: 30,  y: 30, layer: 1),
                tile(4, type: 1, x: 100, y: 30, layer: 1),
                tile(5, type: 1, x: 170, y: 30, layer: 1)
            ],
            numLayers: 2, boardSize: .init(width: 300, height: 100))
        XCTAssertTrue(Solver().isSolvable(board: board, trayCapacity: 7))
    }

    func test_eightDistinctTypes_withSevenSlotTray_isUnsolvable() {
        // 8 tiles, all distinct icon types, no triples possible. Tray fits
        // 7; the 8th tile can never be collected (tray would lock out first).
        // This is a "more tiles than slots" lockout — the canonical
        // unsolvable case for this solver.
        var tiles: [Tile] = []
        for i in 0..<8 {
            tiles.append(tile(i, type: i, x: CGFloat(30 + i * 30), y: 30))
        }
        let board = Board(tiles: tiles, numLayers: 1, boardSize: .init(width: 400, height: 100))
        XCTAssertFalse(Solver().isSolvable(board: board, trayCapacity: 7))
    }

    func test_singleton_solvableByEmptyingBoard() {
        // Per spec, the win condition is "board is empty" — a leftover tile
        // in the tray is fine. So a one-tile board IS solvable: pick it up,
        // board empties, level cleared. (The generator never makes a
        // singleton because the multiple-of-3 invariant prevents it.)
        let board = Board(
            tiles: [tile(0, type: 0, x: 30, y: 30)],
            numLayers: 1, boardSize: .init(width: 100, height: 100))
        XCTAssertTrue(Solver().isSolvable(board: board, trayCapacity: 7))
    }
}
