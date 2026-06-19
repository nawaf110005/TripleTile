import SwiftUI

/// Level-cleared celebration. Auto-advances after a brief pause — the
/// player gets the win moment but doesn't have to tap. § spec 9.
struct LevelClearedView: View {
    @Environment(GameEngine.self) private var engine

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 50, weight: .heavy))
                .foregroundStyle(Theme.success)
            Text("LEVEL \(engine.state.level) CLEAR")
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
                .kerning(1.5)
            Text("+5 coins")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.inkSoft)
            Button {
                engine.nextLevel()
            } label: {
                Text("Next")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Theme.accent, in: RoundedRectangle(cornerRadius: 14))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
            .padding(.top, 6)
        }
        .padding(24)
        .frame(maxWidth: 300)
        .background(Theme.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 18, y: 6)
        .padding(.horizontal, 32)
        .task {
            // Auto-advance after a beat so the player feels flow.
            try? await Task.sleep(for: .seconds(1.4))
            if engine.state.status == .won { engine.nextLevel() }
        }
    }
}
