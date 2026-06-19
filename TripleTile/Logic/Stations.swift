import Foundation

/// Milestone "stations" the player climbs through. Mirrors the Wird app's
/// StationsView pattern: a finite set of named ranks that feel like real
/// progress in an otherwise endless run.
///
/// Pure: no SwiftUI; the home view reads from here.
enum Stations {
    /// Level numbers that are stations. Ordered low → high.
    static let levels: [Int] = [1, 5, 10, 25, 50, 100, 200, 500, 1000]

    /// Human-readable rank name for a station level.
    static func title(_ level: Int) -> String {
        switch level {
        case 1:    return "First Step"
        case 5:    return "Sprout"
        case 10:   return "Climber"
        case 25:   return "Explorer"
        case 50:   return "Tactician"
        case 100:  return "Master"
        case 200:  return "Strategist"
        case 500:  return "Legend"
        case 1000: return "Mythic"
        default:   return "Level \(level)"
        }
    }

    /// The next station the player hasn't reached yet (nil at the very top).
    static func next(after current: Int) -> Int? {
        levels.first { $0 > current }
    }

    /// The highest station the player has reached so far.
    static func reached(at current: Int) -> Int {
        levels.last { $0 <= current } ?? 0
    }

    /// Fraction of progress between the last reached station and the next.
    /// 0 right after reaching a station, 1 just before reaching the next.
    static func progressTowardNext(currentLevel: Int) -> Double {
        let last = reached(at: currentLevel)
        guard let next = next(after: currentLevel) else { return 1 }
        let span = max(1, next - last)
        return min(1, max(0, Double(currentLevel - last) / Double(span)))
    }
}
