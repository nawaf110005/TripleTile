import SwiftUI

/// The play field. Tiles are absolutely positioned with `.zIndex(layer)` so
/// SwiftUI handles the overlap rendering for free. Collectibility is
/// recomputed every render — it has to be, because removing one tile can
/// unblock others.
struct BoardView: View {
    @Environment(GameEngine.self) private var engine

    var body: some View {
        let board = engine.state.board
        let collectible = board.collectibleIds()

        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Theme.boardBackground)

            ForEach(board.tiles) { tile in
                TileView(
                    tile: tile,
                    isCollectible: collectible.contains(tile.id),
                    onTap: { engine.tap(tileId: tile.id) }
                )
                .position(tile.position)
                .zIndex(Double(tile.layer))
                .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(
            width: BoardGenerator.boardSize.width,
            height: BoardGenerator.boardSize.height
        )
        .animation(.spring(response: 0.28, dampingFraction: 0.78), value: board.tiles.count)
    }
}
