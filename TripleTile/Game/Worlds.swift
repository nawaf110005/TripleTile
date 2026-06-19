import SwiftUI

/// Themed "worlds" — every range of levels gets its own colour palette + name.
/// Mirrors Candy Crush's world model. Pure visual styling; no gameplay impact.
/// Add new ones by appending to `all`; coverage is automatic up to the
/// `endLevel` of the last world.
struct World: Sendable, Equatable {
    let name: String
    let symbol: String          // SF Symbol shown on the world banner
    let startLevel: Int
    let endLevel: Int
    let backgroundColors: [Color]
    let accentColor: Color
    let trayColor: Color
}

enum Worlds {
    static let forest = World(
        name: "Forest",
        symbol: "leaf.fill",
        startLevel: 1, endLevel: 9,
        backgroundColors: [
            Color(red: 0.97, green: 0.95, blue: 0.86),
            Color(red: 0.82, green: 0.92, blue: 0.78)
        ],
        accentColor: Color(red: 0.30, green: 0.65, blue: 0.32),
        trayColor: Color(red: 0.22, green: 0.32, blue: 0.20)
    )

    static let ocean = World(
        name: "Ocean",
        symbol: "drop.fill",
        startLevel: 10, endLevel: 24,
        backgroundColors: [
            Color(red: 0.84, green: 0.94, blue: 0.98),
            Color(red: 0.55, green: 0.78, blue: 0.92)
        ],
        accentColor: Color(red: 0.16, green: 0.46, blue: 0.78),
        trayColor: Color(red: 0.12, green: 0.24, blue: 0.42)
    )

    static let volcano = World(
        name: "Volcano",
        symbol: "flame.fill",
        startLevel: 25, endLevel: 49,
        backgroundColors: [
            Color(red: 0.98, green: 0.86, blue: 0.72),
            Color(red: 0.93, green: 0.52, blue: 0.32)
        ],
        accentColor: Color(red: 0.85, green: 0.30, blue: 0.18),
        trayColor: Color(red: 0.35, green: 0.12, blue: 0.08)
    )

    static let storm = World(
        name: "Storm",
        symbol: "bolt.fill",
        startLevel: 50, endLevel: 99,
        backgroundColors: [
            Color(red: 0.88, green: 0.85, blue: 0.95),
            Color(red: 0.55, green: 0.48, blue: 0.78)
        ],
        accentColor: Color(red: 0.42, green: 0.30, blue: 0.78),
        trayColor: Color(red: 0.18, green: 0.12, blue: 0.32)
    )

    static let ice = World(
        name: "Glacier",
        symbol: "snowflake",
        startLevel: 100, endLevel: 199,
        backgroundColors: [
            Color(red: 0.92, green: 0.97, blue: 1.0),
            Color(red: 0.62, green: 0.82, blue: 0.95)
        ],
        accentColor: Color(red: 0.20, green: 0.55, blue: 0.82),
        trayColor: Color(red: 0.10, green: 0.22, blue: 0.36)
    )

    static let mythic = World(
        name: "Mythic",
        symbol: "crown.fill",
        startLevel: 200, endLevel: Int.max,
        backgroundColors: [
            Color(red: 0.10, green: 0.07, blue: 0.18),
            Color(red: 0.32, green: 0.10, blue: 0.42)
        ],
        accentColor: Color(red: 1.0, green: 0.82, blue: 0.32),
        trayColor: Color(red: 0.07, green: 0.05, blue: 0.12)
    )

    static let all: [World] = [forest, ocean, volcano, storm, ice, mythic]

    /// Which world a given level belongs to.
    static func current(for level: Int) -> World {
        all.first { $0.startLevel <= level && level <= $0.endLevel } ?? mythic
    }

    /// Linear gradient ready to use as a SwiftUI background.
    static func gradient(for level: Int) -> LinearGradient {
        let w = current(for: level)
        return LinearGradient(colors: w.backgroundColors,
                              startPoint: .top, endPoint: .bottom)
    }
}
