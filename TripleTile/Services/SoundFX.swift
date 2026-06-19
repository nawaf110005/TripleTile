import AudioToolbox

/// Lightweight sound layer. Uses iOS's built-in system sounds via
/// `AudioServicesPlaySystemSound` — zero asset weight, instant playback, no
/// AVAudioSession setup. Trade-off: limited palette. Swap to custom files
/// (drop AIFF/CAF in Resources, use `AudioServicesCreateSystemSoundID`) when
/// the game ships.
enum SoundFX {
    private static let tickID: SystemSoundID = 1104   // soft "tock"
    private static let matchID: SystemSoundID = 1057  // bright "tink"
    private static let winID: SystemSoundID = 1025    // gentle chime

    /// Light tap when collecting a tile.
    static func tick() {
        AudioServicesPlaySystemSound(tickID)
    }

    /// Bright ding when 3 tiles match and clear.
    static func match() {
        AudioServicesPlaySystemSound(matchID)
    }

    /// Triumphant chime on level cleared.
    static func win() {
        AudioServicesPlaySystemSound(winID)
    }

    /// No lose sound — the system bonk sounded harsh. Failure haptic alone
    /// communicates the loss without grating audio.
    static func lose() { /* intentionally silent */ }
}
