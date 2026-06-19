import SwiftUI

/// Visual tokens. Tile colours live in `IconCatalog` (they're tied to icon
/// type, not theme); everything else (backgrounds, slots, HUD) is here.
enum Theme {
    static let background      = Color(red: 0.96, green: 0.94, blue: 0.90)
    static let boardBackground = Color(red: 0.92, green: 0.88, blue: 0.80)
    static let trayBackground  = Color(red: 0.27, green: 0.20, blue: 0.16)
    static let traySlotEmpty   = Color(red: 0.40, green: 0.32, blue: 0.27)
    static let tileFace        = Color.white.opacity(0.95)
    static let ink             = Color(red: 0.15, green: 0.12, blue: 0.10)
    static let inkSoft         = Color(red: 0.42, green: 0.36, blue: 0.30)
    static let accent          = Color(red: 0.95, green: 0.42, blue: 0.30)
    static let success         = Color(red: 0.30, green: 0.70, blue: 0.40)
}
