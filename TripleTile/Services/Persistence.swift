import Foundation

/// Tiny UserDefaults wrapper for the few things that survive across launches:
/// the player's highest level and their coin balance.
final class Persistence {
    private let defaults: UserDefaults

    private enum Key {
        static let bestLevel = "tripletile.bestLevel"
        /// The level the player is *currently working on* — survives across
        /// relaunches so the journey doesn't reset every cold start.
        static let currentLevel = "tripletile.currentLevel"
        static let coins = "tripletile.coins"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var bestLevel: Int {
        get { defaults.integer(forKey: Key.bestLevel) }
        set { defaults.set(newValue, forKey: Key.bestLevel) }
    }

    /// Defaults to 1 (level 1) on first launch — `UserDefaults.integer` returns
    /// 0 for missing keys, which would be an invalid level.
    var currentLevel: Int {
        get { max(1, defaults.integer(forKey: Key.currentLevel)) }
        set { defaults.set(max(1, newValue), forKey: Key.currentLevel) }
    }

    var coins: Int {
        get { defaults.integer(forKey: Key.coins) }
        set { defaults.set(newValue, forKey: Key.coins) }
    }
}
