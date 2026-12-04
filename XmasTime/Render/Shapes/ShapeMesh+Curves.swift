import Foundation
import simd

nonisolated extension ShapeMesh {
    /// A quadratic curve sampled at `t = k / steps`, `k = 0...steps`.
    static func curve(from: SIMD2<Float>, control: SIMD2<Float>, to: SIMD2<Float>, steps: Int = 12) -> [SIMD2<Float>] {
        (0...steps).map { k in
            let t = Float(k) / Float(steps)
            let u = 1 - t
            return (u * u) * from + (2 * u * t) * control + (t * t) * to
        }
    }

    /// Points around an ellipse, starting at its right-hand extreme.
    static func ellipse(center: SIMD2<Float>, radii: SIMD2<Float>, segments: Int = 24) -> [SIMD2<Float>] {
        var points: [SIMD2<Float>] = []
        points.reserveCapacity(max(segments, 0))
        let circle = unitCircle(segments)
        for k in 0..<max(segments, 0) {
            points.append(ellipsePoint(center: center, radii: radii, k: k, segments: segments, circle: circle))
        }
        return points
    }

    /// The segment counts the scene draws ellipses, fans and stroke dots with.
    private static let tabulatedSegmentCounts = [8, 10, 16, 24, 32]

    /// Indexed by segment count: the cosine and sine of `2 pi k / segments` for every `k`; empty for counts not tabulated.
    private static let unitCircles: [[SIMD2<Float>]] = {
        var tables = [[SIMD2<Float>]](repeating: [], count: tabulatedSegmentCounts.max()! + 1)
        for segments in tabulatedSegmentCounts {
            var table: [SIMD2<Float>] = []
            table.reserveCapacity(segments)
            for k in 0..<segments {
                let angle = 2 * Float.pi * Float(k) / Float(segments)
                table.append(SIMD2(cos(angle), sin(angle)))
            }
            tables[segments] = table
        }
        return tables
    }()

    /// The table for `segments`, or nil when that count is not tabulated.
    static func unitCircle(_ segments: Int) -> [SIMD2<Float>]? {
        segments >= 0 && segments < unitCircles.count && !unitCircles[segments].isEmpty ? unitCircles[segments] : nil
    }

    /// Point `k` of `segments` around the ellipse, taken from `circle` when there is one and computed otherwise;
    /// the same either way.
    @inline(__always)
    static func ellipsePoint(center: SIMD2<Float>, radii: SIMD2<Float>, k: Int, segments: Int,
                             circle: [SIMD2<Float>]?) -> SIMD2<Float> {
        if let circle { return center + SIMD2<Float>(circle[k].x * radii.x, circle[k].y * radii.y) }
        let angle = 2 * Float.pi * Float(k) / Float(segments)
        return center + SIMD2<Float>(cos(angle) * radii.x, sin(angle) * radii.y)
    }
}
