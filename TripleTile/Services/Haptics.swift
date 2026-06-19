import UIKit

/// Triple-match thrives on tactile feedback: a soft tap on tile pickup, a
/// satisfying success on each match, a notification on win/lose.
enum Haptics {
    private static let tickGen = UIImpactFeedbackGenerator(style: .light)
    private static let popGen = UIImpactFeedbackGenerator(style: .medium)
    private static let noteGen = UINotificationFeedbackGenerator()

    static func tick() { tickGen.impactOccurred() }
    static func pop()  { popGen.impactOccurred() }
    static func success() { noteGen.notificationOccurred(.success) }
    static func failure() { noteGen.notificationOccurred(.error) }
}
