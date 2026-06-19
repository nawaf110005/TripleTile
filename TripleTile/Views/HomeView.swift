import SwiftUI

/// The Stations page — Candy Crush style. A winding path of level nodes
/// (left/right zigzag) with a curved dashed connector, milestone "stations"
/// rendered as larger badges, the current level pulsing in accent, and a
/// fixed footer card with the primary Play button.
///
/// On appear, the scroll auto-centers on the current level so the player
/// sees themselves in the middle of the road.
struct HomeView: View {
    @Environment(GameEngine.self) private var engine
    var onPlay: () -> Void

    @State private var pulse: CGFloat = 1.0

    private var currentLevel: Int { engine.state.level }
    private var bestLevel: Int { max(currentLevel, Persistence().bestLevel) }

    /// 3 levels behind the player, 15 ahead — enough to feel like a journey
    /// without rendering 1000 nodes for an endless game.
    private var displayedLevels: [Int] {
        let start = max(1, currentLevel - 3)
        let end = currentLevel + 15
        // Reverse so the *highest* level is at the top of the scroll — feels
        // like climbing up a mountain.
        return Array(start...end).reversed()
    }

    // Layout constants for the journey map.
    private let rowHeight: CGFloat = 100
    private let nodeSize: CGFloat = 64
    private let stationNodeSize: CGFloat = 80

    var body: some View {
        ZStack {
            backdrop

            ScrollViewReader { proxy in
                ScrollView {
                    journeyMap
                        .padding(.top, 40)
                        .padding(.bottom, 240)   // leaves room behind the fixed footer
                }
                .onAppear {
                    // Brief delay so SwiftUI has finished initial layout —
                    // otherwise scrollTo silently no-ops.
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        withAnimation(.easeOut(duration: 0.35)) {
                            proxy.scrollTo("level-\(currentLevel)", anchor: .center)
                        }
                    }
                }
            }
            .safeAreaInset(edge: .top) { topBar }

            footerCard
                .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                pulse = 1.12
            }
        }
    }

    // MARK: - Backdrop

    private var backdrop: some View {
        LinearGradient(
            colors: [
                Color(red: 0.99, green: 0.96, blue: 0.91),
                Color(red: 0.96, green: 0.88, blue: 0.78)
            ],
            startPoint: .top, endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    // MARK: - Top bar (best/coins glance)

    private var topBar: some View {
        let world = Worlds.current(for: currentLevel)
        return HStack(spacing: 10) {
            statChip(icon: "trophy.fill", value: bestLevel)
            statChip(icon: "circle.hexagongrid.fill", value: engine.state.coins)
            Spacer()
            // World badge — shows which themed area the current level is in.
            HStack(spacing: 5) {
                Image(systemName: world.symbol)
                    .font(.system(size: 12, weight: .heavy))
                Text(world.name.uppercased())
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .kerning(0.6)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(world.accentColor, in: Capsule())
            .shadow(color: world.accentColor.opacity(0.4), radius: 4, y: 2)
        }
        .padding(.horizontal, 14)
        .padding(.top, 6)
    }

    private func statChip(icon: String, value: Int) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .heavy))
            Text("\(value)")
                .font(.system(size: 13, weight: .heavy, design: .rounded))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(Theme.accent, in: Capsule())
        .shadow(color: Theme.accent.opacity(0.4), radius: 4, y: 2)
    }

    // MARK: - Journey map

    private var journeyMap: some View {
        let count = displayedLevels.count
        return GeometryReader { geo in
            let w = geo.size.width

            ZStack {
                connectorPath(width: w)
                    .stroke(
                        Theme.accent.opacity(0.45),
                        style: StrokeStyle(lineWidth: 6, lineCap: .round, dash: [3, 10])
                    )

                ForEach(Array(displayedLevels.enumerated()), id: \.element) { idx, level in
                    levelNode(level: level, idx: idx, width: w)
                        .position(
                            x: xPos(idx: idx, width: w),
                            y: yPos(idx: idx)
                        )
                        .id("level-\(level)")
                }
            }
        }
        .frame(height: CGFloat(count) * rowHeight + 80)
    }

    /// Winding zigzag x-position. Uses a sine wave so the path feels organic
    /// rather than mechanical right-angle alternation.
    private func xPos(idx: Int, width: CGFloat) -> CGFloat {
        let centre = width / 2
        let amplitude = min(width * 0.32, 140)
        // Period of about 4 nodes → one full S-curve per 4 levels.
        let angle = Double(idx) * .pi / 2
        return centre + amplitude * CGFloat(sin(angle))
    }

    private func yPos(idx: Int) -> CGFloat {
        CGFloat(idx) * rowHeight + 40
    }

    /// One Path connecting every node centre with quadratic curves —
    /// produces the smooth river-like trail seen in Candy Crush.
    private func connectorPath(width: CGFloat) -> Path {
        Path { p in
            for idx in displayedLevels.indices {
                let x = xPos(idx: idx, width: width)
                let y = yPos(idx: idx)
                if idx == 0 {
                    p.move(to: CGPoint(x: x, y: y))
                } else {
                    let prevX = xPos(idx: idx - 1, width: width)
                    let prevY = yPos(idx: idx - 1)
                    // Control point pulled toward the centre so the curve
                    // bows inward rather than sticking out.
                    let cx = (x + prevX) / 2
                    let cy = (y + prevY) / 2
                    p.addQuadCurve(
                        to: CGPoint(x: x, y: y),
                        control: CGPoint(x: cx, y: cy)
                    )
                }
            }
        }
    }

    // MARK: - Level node

    @ViewBuilder
    private func levelNode(level: Int, idx: Int, width: CGFloat) -> some View {
        let isStation = Stations.levels.contains(level)
        let isCleared = level < currentLevel
        let isCurrent = level == currentLevel
        let isLocked = level > bestLevel
        let size = isStation ? stationNodeSize : nodeSize

        VStack(spacing: 4) {
            ZStack {
                // Outer ring for stations — gold so they look like a milestone
                // medallion.
                if isStation {
                    Circle()
                        .stroke(Color(red: 0.95, green: 0.78, blue: 0.30), lineWidth: 4)
                        .frame(width: size + 8, height: size + 8)
                }

                // Pulsing accent halo on the current level.
                if isCurrent {
                    Circle()
                        .fill(Theme.accent.opacity(0.25))
                        .frame(width: size + 24, height: size + 24)
                        .scaleEffect(pulse)
                }

                Circle()
                    .fill(nodeFill(isCleared: isCleared, isCurrent: isCurrent, isLocked: isLocked))
                    .frame(width: size, height: size)
                    .overlay(
                        Circle().stroke(Color.white.opacity(0.7), lineWidth: 2)
                    )
                    .shadow(color: .black.opacity(0.18), radius: 4, y: 2)

                nodeContent(level: level, isCleared: isCleared, isCurrent: isCurrent, isLocked: isLocked)
            }

            if isStation {
                Text(Stations.title(level))
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .foregroundStyle(isLocked ? Theme.inkSoft : Theme.ink)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Color.white.opacity(0.85), in: Capsule())
                    .shadow(color: .black.opacity(0.08), radius: 1, y: 1)
            }
        }
        .scaleEffect(isCurrent ? 1.08 : 1)
        .onTapGesture {
            // Production rule: only the current level and already-cleared
            // levels are playable. Locked nodes (above the player's best)
            // can't be tapped — no level-skipping in the shipped game.
            guard !isLocked else { return }
            if isCleared {
                engine.jumpToLevel(level)   // replay an old level
            }
            onPlay()
        }
    }

    @ViewBuilder
    private func nodeContent(level: Int, isCleared: Bool, isCurrent: Bool, isLocked: Bool) -> some View {
        if isLocked {
            Image(systemName: "lock.fill")
                .font(.system(size: 18, weight: .heavy))
                .foregroundStyle(.white.opacity(0.85))
        } else if isCleared {
            VStack(spacing: 0) {
                Image(systemName: "star.fill")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(Color(red: 1.0, green: 0.86, blue: 0.32))
                Text("\(level)")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            }
        } else if isCurrent {
            VStack(spacing: 0) {
                Image(systemName: "play.fill")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(.white)
                Text("\(level)")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            }
        } else {
            Text("\(level)")
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
        }
    }

    private func nodeFill(isCleared: Bool, isCurrent: Bool, isLocked: Bool) -> Color {
        if isLocked  { return Color(red: 0.55, green: 0.50, blue: 0.45) }
        if isCurrent { return Theme.accent }
        if isCleared { return Theme.success }
        return Color(red: 0.95, green: 0.78, blue: 0.30) // gold for upcoming
    }

    // MARK: - Footer card (Play button)

    private var footerCard: some View {
        VStack(spacing: 8) {
            Text("LEVEL \(currentLevel)")
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(Theme.inkSoft).kerning(2)
            if let next = Stations.next(after: currentLevel) {
                Text("\(next - currentLevel) to \(Stations.title(next))")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.inkSoft)
            }

            Button(action: onPlay) {
                HStack(spacing: 10) {
                    Image(systemName: "play.fill")
                    Text("Play")
                }
                .font(.system(size: 19, weight: .heavy, design: .rounded))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Theme.accent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .foregroundStyle(.white)
                .shadow(color: Theme.accent.opacity(0.45), radius: 10, y: 4)
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .padding(16)
        .background(
            // Frosted white card so it pops over the map without hiding
            // the path entirely.
            Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(Theme.accent.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.12), radius: 16, y: 4)
        .padding(.horizontal, 18)
        .padding(.bottom, 24)
    }
}
