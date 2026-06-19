import XCTest
@testable import TripleTile

/// Locks down the "every icon count is a multiple of 3" invariant — the
/// single property the entire game relies on. If this regresses, levels
/// become unsolvable in principle, not just in practice.
final class BoardGeneratorTests: XCTestCase {

    func test_counts_alwaysMultipleOfThree_acrossManyLevels() {
        let gen = BoardGenerator(curve: DifficultyCurve(), solver: Solver(nodeBudget: 1))
        for level in 1...40 {
            var rng = SeededRNG(seed: UInt64(level))
            let board = gen.build(difficulty: DifficultyCurve().difficulty(for: level), rng: &rng)
            for (type, count) in board.iconCounts {
                XCTAssertEqual(count % 3, 0,
                    "Icon \(type) at level \(level) has count \(count) (not multiple of 3)")
            }
        }
    }

    func test_totalTiles_equalsNumGroupsTimes3() {
        let curve = DifficultyCurve()
        let gen = BoardGenerator(curve: curve, solver: Solver(nodeBudget: 1))
        for level in 1...10 {
            let diff = curve.difficulty(for: level)
            var rng = SeededRNG(seed: UInt64(level))
            let board = gen.build(difficulty: diff, rng: &rng)
            XCTAssertEqual(board.tiles.count, diff.numGroups * 3,
                "Level \(level) should have \(diff.numGroups * 3) tiles, got \(board.tiles.count)")
        }
    }

    func test_everyIconType_appearsAtLeastOnce() {
        let curve = DifficultyCurve()
        let gen = BoardGenerator(curve: curve, solver: Solver(nodeBudget: 1))
        for level in 1...10 {
            let diff = curve.difficulty(for: level)
            var rng = SeededRNG(seed: UInt64(level))
            let board = gen.build(difficulty: diff, rng: &rng)
            let typesPresent = Set(board.tiles.map(\.iconType))
            XCTAssertEqual(typesPresent.count, diff.numIconTypes,
                "Level \(level): expected \(diff.numIconTypes) distinct types, got \(typesPresent.count)")
        }
    }

    func test_seededRNG_isReproducible() {
        let curve = DifficultyCurve()
        let gen = BoardGenerator(curve: curve, solver: Solver(nodeBudget: 1))
        let diff = curve.difficulty(for: 5)
        var rng1 = SeededRNG(seed: 42)
        var rng2 = SeededRNG(seed: 42)
        let b1 = gen.build(difficulty: diff, rng: &rng1)
        let b2 = gen.build(difficulty: diff, rng: &rng2)
        XCTAssertEqual(b1.tiles.map(\.iconType), b2.tiles.map(\.iconType))
        XCTAssertEqual(b1.tiles.map(\.layer), b2.tiles.map(\.layer))
    }

    func test_generate_returnsSolvableBoard_atEveryLevel() {
        // Light-budget solver — generation should still produce solvable
        // boards thanks to the retry+ease loop.
        let curve = DifficultyCurve()
        let gen = BoardGenerator(curve: curve, solver: Solver(nodeBudget: 4000))
        for level in 1...8 {
            var rng = SeededRNG(seed: UInt64(level))
            let (board, diff) = gen.generate(level: level, rng: &rng)
            XCTAssertTrue(
                Solver(nodeBudget: 6000).isSolvable(board: board, trayCapacity: diff.traySlots),
                "Generated board at level \(level) is not solvable")
        }
    }
}
