import SwiftUI

/// Shown while the solver is grinding a fresh board on a background thread.
/// At low levels the board is ready almost instantly and the player sees this
/// for one frame; at level 200+ it can stick for several seconds — without
/// it, those seconds feel like a freeze.
struct GeneratingView: View {
    let level: Int
    @State private var spin: CGFloat = 0
    @State private var dotPhase: Int = 0

    var body: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .stroke(Theme.accent.opacity(0.18), lineWidth: 8)
                    .frame(width: 80, height: 80)
                Circle()
                    .trim(from: 0, to: 0.28)
                    .stroke(Theme.accent, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .frame(width: 80, height: 80)
                    .rotationEffect(.degrees(Double(spin)))
                Image(systemName: "circle.hexagongrid.fill")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(Theme.accent)
            }

            VStack(spacing: 4) {
                Text("Building level \(level)\(dots)")
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .monospacedDigit()
                Text("Verifying this board is solvable")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.inkSoft)
            }
        }
        .padding(28)
        .frame(maxWidth: 280)
        .background(Theme.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 18, y: 6)
        .onAppear {
            withAnimation(.linear(duration: 1).repeatForever(autoreverses: false)) {
                spin = 360
            }
            // Cycle ellipsis dots so the player can see the screen is alive
            // even when the spinner momentarily stalls.
            Task { @MainActor in
                while !Task.isCancelled {
                    try? await Task.sleep(for: .milliseconds(400))
                    dotPhase = (dotPhase + 1) % 4
                }
            }
        }
    }

    private var dots: String {
        String(repeating: ".", count: dotPhase)
    }
}
