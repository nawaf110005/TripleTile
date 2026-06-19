import SwiftUI

/// One tile on the board. Covered tiles dim + slightly shrink so the player
/// can clearly tell what's tappable (§ spec 1 + 9).
struct TileView: View {
    let tile: Tile
    let isCollectible: Bool
    let onTap: () -> Void

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Theme.tileFace)
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(IconCatalog.color(for: tile.iconType).opacity(0.4), lineWidth: 1.5)
                )
                .shadow(color: .black.opacity(0.12), radius: 1, y: 1)

            iconLayer
                .padding(4)

            stateOverlay
        }
        .frame(width: tile.size.width, height: tile.size.height)
        .opacity(isCollectible ? 1 : 0.42)
        .scaleEffect(isCollectible ? 1 : 0.94)
        .animation(.easeOut(duration: 0.18), value: isCollectible)
        .contentShape(Rectangle())
        .onTapGesture { if isCollectible { onTap() } }
    }

    @ViewBuilder
    private var iconLayer: some View {
        switch tile.state {
        case .hidden where !isCollectible:
            Image(systemName: "questionmark")
                .font(.system(size: 22, weight: .heavy))
                .foregroundStyle(Theme.inkSoft)
        default:
            Image(systemName: IconCatalog.symbol(for: tile.iconType))
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(IconCatalog.color(for: tile.iconType))
        }
    }

    @ViewBuilder
    private var stateOverlay: some View {
        switch tile.state {
        case .locked:
            Image(systemName: "lock.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
                .padding(4)
                .background(Color.black.opacity(0.7), in: Circle())
                .offset(x: tile.size.width / 2 - 14, y: -tile.size.height / 2 + 14)
        case .frozen:
            Image(systemName: "snowflake")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
                .padding(4)
                .background(Color.blue.opacity(0.8), in: Circle())
                .offset(x: tile.size.width / 2 - 14, y: -tile.size.height / 2 + 14)
        case .bomb:
            Image(systemName: "burst.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
                .padding(4)
                .background(Color.red.opacity(0.85), in: Circle())
                .offset(x: tile.size.width / 2 - 14, y: -tile.size.height / 2 + 14)
        default:
            EmptyView()
        }
    }
}
