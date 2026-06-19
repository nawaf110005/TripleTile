import Foundation

/// One of several visual silhouettes for a level's tile pile. Cycles by
/// level so every level looks different — no two adjacent levels share a
/// shape. Solves the "all maps look the same" feedback.
///
/// Each shape returns a *mask* of valid grid cells; the existing per-layer
/// scatter logic then picks tile positions from inside the mask.
enum LayoutShape: Int, CaseIterable, Sendable {
    case scatter   // rectangle — the classic "tile pile"
    case diamond   // rhombus — Manhattan radius from centre
    case pyramid   // triangle pointing up
    case hexagon   // hex cluster — six-sided radius

    /// Cycles through every shape level by level. Level 1 = scatter,
    /// 2 = diamond, 3 = pyramid, 4 = hexagon, 5 = scatter again, …
    static func forLevel(_ level: Int) -> LayoutShape {
        let all = LayoutShape.allCases
        let idx = (max(level, 1) - 1) % all.count
        return all[idx]
    }

    /// Set of grid cells inside this shape, for an `rows × cols` board.
    /// Cells live in row-major order; (0, 0) is top-left.
    func mask(rows: Int, cols: Int) -> Set<GridCell> {
        switch self {
        case .scatter:
            return scatter(rows: rows, cols: cols)
        case .diamond:
            return diamond(rows: rows, cols: cols)
        case .pyramid:
            return pyramid(rows: rows, cols: cols)
        case .hexagon:
            return hexagon(rows: rows, cols: cols)
        }
    }

    // MARK: - Masks

    private func scatter(rows: Int, cols: Int) -> Set<GridCell> {
        var out: Set<GridCell> = []
        for r in 0..<rows {
            for c in 0..<cols {
                out.insert(GridCell(r, c))
            }
        }
        return out
    }

    private func diamond(rows: Int, cols: Int) -> Set<GridCell> {
        let cy = Double(rows - 1) / 2
        let cx = Double(cols - 1) / 2
        let radius = min(Double(rows), Double(cols)) / 2 + 0.5
        var out: Set<GridCell> = []
        for r in 0..<rows {
            for c in 0..<cols {
                let d = abs(Double(r) - cy) + abs(Double(c) - cx)
                if d <= radius { out.insert(GridCell(r, c)) }
            }
        }
        return out
    }

    /// Pyramid: a triangle widening top-to-bottom. Top row gets one tile,
    /// bottom row gets the full width.
    private func pyramid(rows: Int, cols: Int) -> Set<GridCell> {
        let cx = Double(cols - 1) / 2
        var out: Set<GridCell> = []
        for r in 0..<rows {
            // half-width grows linearly with row index.
            let fraction = Double(r + 1) / Double(rows)
            let halfWidth = fraction * (Double(cols) / 2)
            for c in 0..<cols {
                if abs(Double(c) - cx) <= halfWidth {
                    out.insert(GridCell(r, c))
                }
            }
        }
        return out
    }

    /// Hexagon: a six-sided shape using axial-distance-from-centre.
    /// Simplified: a circle with Euclidean radius, then carved by hex-axis bias.
    private func hexagon(rows: Int, cols: Int) -> Set<GridCell> {
        let cy = Double(rows - 1) / 2
        let cx = Double(cols - 1) / 2
        let radius = (min(Double(rows), Double(cols)) / 2) + 0.3
        var out: Set<GridCell> = []
        for r in 0..<rows {
            for c in 0..<cols {
                let dx = Double(c) - cx
                let dy = Double(r) - cy
                // Hex-flavoured: shorten the diagonal so corners get trimmed.
                let hexDist = max(abs(dx), abs(dy), abs(dx + dy) * 0.5)
                if hexDist <= radius { out.insert(GridCell(r, c)) }
            }
        }
        return out
    }
}

/// A single (row, column) grid cell. Hashable so we can put it in a `Set`.
struct GridCell: Hashable, Sendable {
    let row: Int
    let col: Int
    init(_ row: Int, _ col: Int) { self.row = row; self.col = col }
}
