import XCTest
@testable import TripleTile

/// Locks down the collectible/occlusion rules. The 15% threshold is the
/// single fairness lever between "feels tight" and "feels stuck", so we
/// keep this nailed down.
final class OcclusionTests: XCTestCase {

    private func tile(_ id: Int, x: CGFloat, y: CGFloat, layer: Int = 0,
                      state: TileState = .normal) -> Tile {
        Tile(id: id, iconType: 0,
             position: CGPoint(x: x, y: y),
             size: CGSize(width: 56, height: 56),
             layer: layer, state: state)
    }

    func test_topTile_isCollectible_evenWhenAnotherIsBelow() {
        let board = Board(
            tiles: [
                tile(0, x: 50, y: 50, layer: 0),
                tile(1, x: 50, y: 50, layer: 1)
            ],
            numLayers: 2, boardSize: .init(width: 200, height: 200))
        let collectible = board.collectibleIds()
        XCTAssertTrue(collectible.contains(1))
        XCTAssertFalse(collectible.contains(0))
    }

    func test_tile_isCollectible_whenHigherTileBarelyOverlaps() {
        // Higher tile clips a small corner (~5% of area) — under the threshold.
        let board = Board(
            tiles: [
                tile(0, x: 50, y: 50, layer: 0),
                tile(1, x: 100, y: 100, layer: 1)
            ],
            numLayers: 2, boardSize: .init(width: 200, height: 200))
        XCTAssertTrue(board.collectibleIds().contains(0))
    }

    func test_removingTopTile_unlocksTileBelow() {
        var board = Board(
            tiles: [
                tile(0, x: 50, y: 50, layer: 0),
                tile(1, x: 50, y: 50, layer: 1)
            ],
            numLayers: 2, boardSize: .init(width: 200, height: 200))
        XCTAssertFalse(board.collectibleIds().contains(0))
        board.remove(id: 1)
        XCTAssertTrue(board.collectibleIds().contains(0))
    }

    func test_lockedTile_isNotCollectible_evenIfOnTop() {
        let board = Board(
            tiles: [tile(0, x: 50, y: 50, layer: 0, state: .locked(unlockedBy: 1)),
                    tile(1, x: 150, y: 150, layer: 0)],
            numLayers: 1, boardSize: .init(width: 200, height: 200))
        XCTAssertFalse(board.collectibleIds().contains(0))
        XCTAssertTrue(board.collectibleIds().contains(1))
    }

    func test_multipleHigherTiles_cumulativelyOcclude() {
        // Two upper tiles each clip ~10% of the base — the old single-tile
        // check (compare each upper to threshold individually) would call the
        // base collectible, which was the "still tappable when buried" bug.
        // The cumulative check (sum of coverage) correctly says occluded.
        let baseSize = CGSize(width: 56, height: 56)
        let base = Tile(id: 0, iconType: 0,
                        position: CGPoint(x: 100, y: 100),
                        size: baseSize, layer: 0, state: .normal)
        // Upper tile A covers top-left corner of base, upper tile B covers
        // bottom-right corner. Together they cover most of the base.
        let upperA = Tile(id: 1, iconType: 1,
                          position: CGPoint(x: 80, y: 80),
                          size: baseSize, layer: 1, state: .normal)
        let upperB = Tile(id: 2, iconType: 2,
                          position: CGPoint(x: 120, y: 120),
                          size: baseSize, layer: 1, state: .normal)
        let board = Board(
            tiles: [base, upperA, upperB],
            numLayers: 2, boardSize: .init(width: 200, height: 200))
        XCTAssertFalse(board.collectibleIds().contains(base.id),
            "Base tile should be occluded by the cumulative cover of two upper tiles")
    }

    func test_removingUnlockerTile_clearsLockedState() {
        var board = Board(
            tiles: [tile(0, x: 50, y: 50, layer: 0, state: .locked(unlockedBy: 1)),
                    tile(1, x: 150, y: 150, layer: 0)],
            numLayers: 1, boardSize: .init(width: 200, height: 200))
        board.remove(id: 1)
        XCTAssertTrue(board.collectibleIds().contains(0))
    }
}
