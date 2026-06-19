import Foundation

/// Maps level number to `Difficulty`. Five dials, each clamped so boards
/// still fit a phone screen even at very high N (§ spec 5). Parameters are
/// loaded from `difficulty.json`; compiled defaults are the fallback.
struct DifficultyCurve: Sendable {
    let config: Config

    struct Config: Codable, Equatable, Sendable {
        struct TraySlots: Codable, Equatable { let easyLevels: Int; let easyValue: Int; let standardValue: Int }
        struct IconTypes: Codable, Equatable { let base: Int; let perStepN: Int; let max: Int }
        struct NumGroups: Codable, Equatable { let iconTypeMultiplier: Int; let linearN: Int; let max: Int }
        struct NumLayers: Codable, Equatable { let base: Int; let perStepN: Int; let max: Int }
        struct OverlapDensity: Codable, Equatable { let base: Double; let perLevel: Double; let max: Double }
        struct EventChance: Codable, Equatable { let startsAtLevel: Int; let perLevel: Double; let max: Double }

        let traySlots: TraySlots
        let numIconTypes: IconTypes
        let numGroups: NumGroups
        let numLayers: NumLayers
        let overlapDensity: OverlapDensity
        let eventChance: EventChance

        /// Hard-coded defaults that match the documented curve in the README.
        /// Used when `difficulty.json` is missing or malformed.
        static let defaults = Config(
            traySlots: TraySlots(easyLevels: 3, easyValue: 8, standardValue: 7),
            numIconTypes: IconTypes(base: 3, perStepN: 3, max: 8),
            numGroups: NumGroups(iconTypeMultiplier: 2, linearN: 1, max: 40),
            numLayers: NumLayers(base: 2, perStepN: 4, max: 6),
            overlapDensity: OverlapDensity(base: 0.30, perLevel: 0.03, max: 0.85),
            eventChance: EventChance(startsAtLevel: 4, perLevel: 0.05, max: 0.50)
        )
    }

    init(config: Config = .defaults) {
        self.config = config
    }

    /// Try to load from a bundled JSON; fall back to compiled defaults.
    static func loadFromBundle(filename: String = "difficulty", bundle: Bundle = .main) -> DifficultyCurve {
        guard
            let url = bundle.url(forResource: filename, withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let cfg = try? JSONDecoder().decode(Config.self, from: data)
        else {
            return DifficultyCurve(config: .defaults)
        }
        return DifficultyCurve(config: cfg)
    }

    func difficulty(for level: Int) -> Difficulty {
        let N = max(1, level)
        let c = config

        let traySlots = N <= c.traySlots.easyLevels ? c.traySlots.easyValue : c.traySlots.standardValue
        let numIconTypes = min(c.numIconTypes.base + (N - 1) / c.numIconTypes.perStepN, c.numIconTypes.max)
        let rawGroups = numIconTypes * c.numGroups.iconTypeMultiplier + N * c.numGroups.linearN
        let numGroups = min(rawGroups, c.numGroups.max)
        let numLayers = min(c.numLayers.base + N / c.numLayers.perStepN, c.numLayers.max)
        let overlapDensity = min(c.overlapDensity.base + Double(N) * c.overlapDensity.perLevel, c.overlapDensity.max)
        let eventChance: Double = {
            guard N >= c.eventChance.startsAtLevel else { return 0 }
            return min(Double(N - c.eventChance.startsAtLevel + 1) * c.eventChance.perLevel, c.eventChance.max)
        }()

        return Difficulty(
            traySlots: traySlots,
            numIconTypes: max(2, numIconTypes),       // 2 is the minimum interesting board
            numGroups: max(numIconTypes, numGroups),  // at least one group per icon type
            numLayers: max(1, numLayers),
            overlapDensity: max(0, min(1, overlapDensity)),
            eventChance: max(0, min(1, eventChance))
        )
    }

    /// One step easier — used by the generator after a solvability retry
    /// fails. Drops a layer first (the most aggressive lever), then trims
    /// groups, then thins icon types.
    func ease(_ difficulty: Difficulty) -> Difficulty {
        var d = difficulty
        if d.numLayers > 1 {
            d = Difficulty(traySlots: d.traySlots, numIconTypes: d.numIconTypes,
                           numGroups: d.numGroups, numLayers: d.numLayers - 1,
                           overlapDensity: d.overlapDensity, eventChance: d.eventChance)
        } else if d.numGroups > d.numIconTypes {
            d = Difficulty(traySlots: d.traySlots, numIconTypes: d.numIconTypes,
                           numGroups: d.numGroups - 1, numLayers: d.numLayers,
                           overlapDensity: d.overlapDensity, eventChance: 0)
        } else if d.numIconTypes > 2 {
            d = Difficulty(traySlots: d.traySlots, numIconTypes: d.numIconTypes - 1,
                           numGroups: max(d.numIconTypes - 1, d.numGroups - 2),
                           numLayers: d.numLayers, overlapDensity: max(0.30, d.overlapDensity - 0.1),
                           eventChance: 0)
        }
        return d
    }
}
