import XCTest
@testable import TripleTile

final class MatchRulesTests: XCTestCase {

    private func tile(_ id: Int, type: Int) -> Tile {
        Tile(id: id, iconType: type,
             position: .zero,
             size: CGSize(width: 56, height: 56),
             layer: 0, state: .normal)
    }

    func test_threeOfAKind_clearsTrayAndReturnsMatched() {
        var tray = Tray(capacity: 7)
        _ = tray.add(tile(0, type: 1))
        _ = tray.add(tile(1, type: 1))
        let matched = tray.add(tile(2, type: 1))
        XCTAssertEqual(matched.count, 3)
        XCTAssertTrue(tray.isEmpty)
    }

    func test_mixedTray_clearsOnlyTheMatchedThree() {
        var tray = Tray(capacity: 7)
        _ = tray.add(tile(0, type: 1))
        _ = tray.add(tile(1, type: 2))
        _ = tray.add(tile(2, type: 1))
        let matched = tray.add(tile(3, type: 1))
        XCTAssertEqual(matched.count, 3)
        XCTAssertEqual(matched.map(\.iconType), [1, 1, 1])
        XCTAssertEqual(tray.tiles.count, 1)
        XCTAssertEqual(tray.tiles.first?.iconType, 2)
    }

    func test_fullTrayWithoutMatch_islockedOut() {
        var tray = Tray(capacity: 7)
        // 7 distinct types — no triple possible.
        for i in 0..<7 { _ = tray.add(tile(i, type: i)) }
        XCTAssertTrue(tray.isFull)
        XCTAssertTrue(tray.isLockedOut)
    }

    func test_fullTrayWithThreeOfAKind_isNotLockedOut() {
        // 3 of type 0, 4 distinct others. Tray.add resolved the match on add,
        // so the post-state has 4 distinct tiles and is NOT full or locked.
        var tray = Tray(capacity: 7)
        _ = tray.add(tile(0, type: 0))
        _ = tray.add(tile(1, type: 1))
        _ = tray.add(tile(2, type: 0))
        _ = tray.add(tile(3, type: 2))
        _ = tray.add(tile(4, type: 0))    // triggers clear of three type-0s
        XCTAssertEqual(tray.tiles.count, 2)
        XCTAssertFalse(tray.isFull)
        XCTAssertFalse(tray.isLockedOut)
    }

    /// Belt-and-suspenders sanity test against the "I added 3 of the same
    /// type and no match fired" complaint. Tries every interleaving of two
    /// distractor tiles among the three matchers — every one must clear.
    func test_match_alwaysFires_regardlessOfOrder() {
        let orders: [[Int]] = [
            [1, 1, 1, 2, 3],
            [1, 2, 1, 3, 1],
            [2, 1, 3, 1, 1],
            [3, 2, 1, 1, 1],
            [2, 1, 1, 3, 1],
            [1, 2, 3, 1, 1]
        ]
        for sequence in orders {
            var tray = Tray(capacity: 7)
            var totalMatched: [Tile] = []
            for (i, type) in sequence.enumerated() {
                let matched = tray.add(tile(i, type: type))
                totalMatched.append(contentsOf: matched)
            }
            XCTAssertEqual(totalMatched.count, 3,
                "Sequence \(sequence) should have matched 3 of type 1")
            XCTAssertEqual(tray.tiles.count, 2,
                "Sequence \(sequence) should leave 2 distractors in the tray")
        }
    }

    func test_removeFirstThree_takesOutTheOldestEntries() {
        var tray = Tray(capacity: 7)
        for i in 0..<5 { _ = tray.add(tile(i, type: i % 2)) }
        // First 5 are types [0, 1, 0, 1, 0]; first triple of type 0
        // self-resolves on add #5, leaving [type 1, type 1]. removeFirst(3)
        // is a no-op beyond the 2 available, so we add deterministic input:
        tray = Tray(capacity: 7)
        _ = tray.add(tile(0, type: 0))
        _ = tray.add(tile(1, type: 1))
        _ = tray.add(tile(2, type: 2))
        _ = tray.add(tile(3, type: 3))
        tray.removeFirst(3)
        XCTAssertEqual(tray.tiles.count, 1)
        XCTAssertEqual(tray.tiles[0].iconType, 3)
    }
}
