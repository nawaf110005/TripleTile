import SwiftUI

/// Lose screen. Two actions:
///   1. Retry the current level (fresh seed).
///   2. Back to the stations map.
///
/// The rewarded-ad button is removed for v1.0 — without a real ad network
/// wired, showing a "Watch ad" button that does nothing would mislead users
/// and risk an App Review rejection. Re-introduce when `AdService` has a
/// real implementation behind it.
struct GameOverView: View {
    @Environment(GameEngine.self) private var engine
    var onHome: () -> Void = {}

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "xmark.octagon.fill")
                .font(.system(size: 46, weight: .heavy))
                .foregroundStyle(Theme.accent)

            VStack(spacing: 2) {
                Text("Reached level \(engine.state.level)")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text("Score \(engine.state.score)")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.inkSoft)
            }

            VStack(spacing: 10) {
                Button {
                    engine.retryCurrentLevel()
                } label: {
                    Text("Retry level \(engine.state.level)")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Theme.accent, in: RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                Button(action: onHome) {
                    Text("Back to map")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.inkSoft)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 4)
        }
        .padding(22)
        .frame(maxWidth: 300)
        .background(Theme.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 18, y: 6)
        .padding(.horizontal, 32)
    }
}
