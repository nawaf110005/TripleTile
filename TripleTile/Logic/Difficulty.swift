import Foundation

/// One level's tuning. Produced by `DifficultyCurve.difficulty(for:)` from the
/// level number, and consumed by the generator. Plain value type so the
/// solver's tests can construct arbitrary scenarios without going through the
/// curve.
struct Difficulty: Equatable, Codable {
    let traySlots: Int
    let numIconTypes: Int
    let numGroups: Int
    let numLayers: Int
    let overlapDensity: Double   // 0...1 — fraction of grid-cell shrink
    let eventChance: Double      // 0...1 — probability a tile receives an event

    /// Total tiles on the board (always a multiple of 3).
    var numTiles: Int { numGroups * 3 }

    /// "Easiest" preset — what the generator falls back to when the curve's
    /// solvability retries all fail. Always solvable by construction.
    static let easiest = Difficulty(
        traySlots: 8,
        numIconTypes: 3,
        numGroups: 6,
        numLayers: 2,
        overlapDensity: 0.30,
        eventChance: 0.0
    )
}
