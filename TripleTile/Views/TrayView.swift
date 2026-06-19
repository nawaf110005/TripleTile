import SwiftUI

/// The bottom slot bar. Tiles are rendered by **stable id** instead of by
/// fixed slot index, so SwiftUI's diff animates the actual tile views — they
/// slide cleanly to their new positions on match-clear, rather than each slot
/// morphing its content into a different icon. That was the "cards moving
/// buggy" look.
struct TrayView: View {
    @Environment(GameEngine.self) private var engine

    private var tray: Tray { engine.state.tray }

    private var emptyCount: Int { max(0, tray.capacity - tray.tiles.count) }

    var body: some View {
        HStack(spacing: 6) {
            ForEach(tray.tiles, id: \.id) { tile in
                tileSlot(tile)
                    .transition(.asymmetric(
                        insertion: .scale(scale: 0.6).combined(with: .opacity),
                        removal: .scale(scale: 1.3).combined(with: .opacity)
                    ))
            }
            ForEach(0..<emptyCount, id: \.self) { _ in
                emptySlot()
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(Theme.trayBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .animation(.spring(response: 0.32, dampingFraction: 0.78), value: tray.tiles.map(\.id))
    }

    private func tileSlot(_ tile: Tile) -> some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(Theme.traySlotEmpty)
            .frame(width: 40, height: 44)
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Theme.tileFace)
                    .overlay(
                        Image(systemName: IconCatalog.symbol(for: tile.iconType))
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(IconCatalog.color(for: tile.iconType))
                    )
                    .padding(3)
            )
    }

    private func emptySlot() -> some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(Theme.traySlotEmpty)
            .frame(width: 40, height: 44)
    }
}
