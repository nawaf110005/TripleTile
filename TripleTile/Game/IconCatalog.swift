import SwiftUI

/// Maps integer icon types to SF Symbols + tile colours. Eight types means
/// at most 8 distinct icons appear on a single board (the curve's hard cap).
/// All chosen symbols are distinguishable by shape — not colour alone — so
/// they're colourblind-friendly (§ spec 9).
enum IconCatalog {
    static let count = 12

    static func symbol(for type: Int) -> String {
        symbols[((type % count) + count) % count]
    }

    static func color(for type: Int) -> Color {
        colors[((type % count) + count) % count]
    }

    /// Twelve distinct *shapes* — important for colourblind users (§ spec 9).
    /// Never reuse a silhouette; pick symbols that look different at the
    /// 26pt tile size used in TileView.
    private static let symbols: [String] = [
        "heart.fill",
        "leaf.fill",
        "moon.stars.fill",
        "drop.fill",
        "flame.fill",
        "bolt.fill",
        "star.fill",
        "snowflake",
        "cloud.fill",
        "shield.fill",
        "crown.fill",
        "pawprint.fill"
    ]

    private static let colors: [Color] = [
        Color(red: 0.93, green: 0.27, blue: 0.30),  // red
        Color(red: 0.30, green: 0.69, blue: 0.31),  // green
        Color(red: 0.31, green: 0.45, blue: 0.85),  // indigo
        Color(red: 0.20, green: 0.66, blue: 0.78),  // cyan
        Color(red: 0.98, green: 0.55, blue: 0.18),  // orange
        Color(red: 0.96, green: 0.81, blue: 0.18),  // yellow
        Color(red: 0.79, green: 0.36, blue: 0.74),  // magenta
        Color(red: 0.54, green: 0.76, blue: 0.86),  // pale blue
        Color(red: 0.55, green: 0.55, blue: 0.60),  // slate
        Color(red: 0.30, green: 0.18, blue: 0.55),  // deep purple
        Color(red: 0.85, green: 0.62, blue: 0.18),  // bronze
        Color(red: 0.40, green: 0.22, blue: 0.12)   // brown
    ]
}
