import SwiftUI

/// Top bar: level, score, coins; power-up row below the score. Coin balance
/// is shown because future ads/IAPs will spend/award them.
struct HUDView: View {
    @Environment(GameEngine.self) private var engine

    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("LEVEL")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(Theme.inkSoft).kerning(1.5)
                    Text("\(engine.state.level)")
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .contentTransition(.numericText())
                }
                Spacer()
                stat(label: "SCORE", value: engine.state.score)
                stat(label: "COINS", value: engine.state.coins)
            }

            HStack(spacing: 10) {
                ForEach(PowerUp.allCases) { pu in
                    powerUpButton(pu)
                }
            }
        }
    }

    private func stat(label: String, value: Int) -> some View {
        VStack(spacing: 0) {
            Text(label)
                .font(.system(size: 10, weight: .heavy))
                .foregroundStyle(Theme.inkSoft).kerning(1.5)
            Text("\(value)")
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
                .contentTransition(.numericText())
        }
    }

    private func powerUpButton(_ pu: PowerUp) -> some View {
        let remaining = engine.state.powerUpsRemaining[pu] ?? 0
        let enabled = remaining > 0 && engine.state.status == .playing
        return Button {
            engine.use(pu)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: pu.symbol)
                    .font(.system(size: 16, weight: .bold))
                Text("\(remaining)")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(enabled ? Theme.accent : Theme.inkSoft.opacity(0.4),
                        in: RoundedRectangle(cornerRadius: 12))
            .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}
