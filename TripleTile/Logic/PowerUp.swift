import Foundation

/// Helper tools the player can spend each level. Adding a power-up = (a) add
/// a case here, (b) implement the effect in `GameEngine.use(_:)`, (c) wire a
/// button in `HUDView`. The "ad / IAP" hook hangs off (b) — see § spec 8.
enum PowerUp: String, CaseIterable, Identifiable, Hashable {
    /// Return the last collected tile to the board.
    case undo
    /// Re-randomise icon assignment across remaining tiles.
    case shuffle
    /// Pull 3 tiles out of the tray to a side holder (frees slots).
    case removeThree

    var id: String { rawValue }

    var title: String {
        switch self {
        case .undo:        return "Undo"
        case .shuffle:     return "Shuffle"
        case .removeThree: return "Remove 3"
        }
    }

    var symbol: String {
        switch self {
        case .undo:        return "arrow.uturn.backward.circle.fill"
        case .shuffle:     return "shuffle.circle.fill"
        case .removeThree: return "tray.and.arrow.up.fill"
        }
    }
}
