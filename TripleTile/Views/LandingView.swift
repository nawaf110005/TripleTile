import SwiftUI

/// The very first screen: brand + headline + one big "Continue" button that
/// takes the player to the Stations page. Kept deliberately minimal — no
/// settings, no menus — so the path to playing is one tap from app launch.
struct LandingView: View {
    @Environment(GameEngine.self) private var engine
    var onContinue: () -> Void

    @State private var floatPhase: CGFloat = 0

    var body: some View {
        ZStack {
            backdrop

            VStack(spacing: 0) {
                Spacer(minLength: 30)
                heroTiles
                Spacer(minLength: 24)
                titleBlock
                Spacer(minLength: 24)
                continueButton
                Spacer(minLength: 40)
                footer
            }
            .padding(.horizontal, 28)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                floatPhase = 1
            }
        }
    }

    // MARK: - Backdrop

    private var backdrop: some View {
        LinearGradient(
            colors: [
                Color(red: 0.99, green: 0.96, blue: 0.91),
                Color(red: 0.97, green: 0.90, blue: 0.82)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    // MARK: - Hero — three sample tiles arranged in a triangle, gently floating

    private var heroTiles: some View {
        ZStack {
            sampleTile(symbol: "heart.fill",       color: IconCatalog.color(for: 0))
                .offset(x: -64, y: 36 - 8 * floatPhase)
                .rotationEffect(.degrees(-8))
            sampleTile(symbol: "moon.stars.fill",  color: IconCatalog.color(for: 2))
                .offset(x:  64, y: 36 - 8 * floatPhase)
                .rotationEffect(.degrees(8))
            sampleTile(symbol: "star.fill",        color: IconCatalog.color(for: 6))
                .offset(x:   0, y: -36 - 4 * floatPhase)
                .rotationEffect(.degrees(0))
                .shadow(color: Theme.accent.opacity(0.35), radius: 12, y: 4)
        }
        .frame(height: 200)
    }

    private func sampleTile(symbol: String, color: Color) -> some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Theme.tileFace)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(color.opacity(0.45), lineWidth: 2)
            )
            .overlay(
                Image(systemName: symbol)
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(color)
            )
            .frame(width: 80, height: 80)
            .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
    }

    // MARK: - Title + tagline

    private var titleBlock: some View {
        VStack(spacing: 8) {
            Text("TripleTile")
                .font(.system(size: 44, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("Match three. Climb forever.")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.inkSoft)
        }
    }

    // MARK: - CTA

    private var continueButton: some View {
        let label = engine.state.level > 1
            ? "Continue — level \(engine.state.level)"
            : "Tap to start"

        return Button(action: onContinue) {
            HStack(spacing: 10) {
                Image(systemName: "play.fill")
                Text(label)
            }
            .font(.system(size: 18, weight: .heavy, design: .rounded))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(Theme.accent, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .foregroundStyle(.white)
            .shadow(color: Theme.accent.opacity(0.45), radius: 14, y: 6)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Footer

    private var footer: some View {
        Text("v0.1  ·  Offline, no account")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(Theme.inkSoft.opacity(0.7))
    }
}
