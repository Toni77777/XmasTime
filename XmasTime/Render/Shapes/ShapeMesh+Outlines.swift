import CoreGraphics
import simd

nonisolated extension ShapeMesh {
    /// Neighbours closer than this are one point, points.
    static let mergeDistance: Float = 0.001

    /// One point list per subpath of the flattened path. A subpath that is never closed explicitly
    /// is still treated as closed. Neighbouring points closer than 0.001 are merged, the last against the first too.
    static func polygons(from path: CGPath, flatness: CGFloat = 0.05) -> [[SIMD2<Float>]] {
        var result: [[SIMD2<Float>]] = []
        var current: [SIMD2<Float>] = []

        func finish() {
            let points = mergingNeighbours(current)
            if points.count >= 3 { result.append(points) }
            current = []
        }

        path.flattened(threshold: flatness).applyWithBlock { pointer in
            let element = pointer.pointee
            switch element.type {
            case .moveToPoint:
                finish()
                current = [SIMD2<Float>(Float(element.points[0].x), Float(element.points[0].y))]
            case .addLineToPoint:
                current.append(SIMD2<Float>(Float(element.points[0].x), Float(element.points[0].y)))
            case .closeSubpath:
                finish()
            default:
                break
            }
        }
        finish()
        return result
    }

    /// The ring with neighbours closer than `mergeDistance` merged, the last against the first too.
    /// The ring itself when there is nothing to merge.
    static func mergingNeighbours(_ ring: [SIMD2<Float>]) -> [SIMD2<Float>] {
        if hasNoCloseNeighbours(ring, closed: true) { return ring }
        var points: [SIMD2<Float>] = []
        points.reserveCapacity(ring.count)
        for p in ring where points.last.map({ simd_length($0 - p) >= mergeDistance }) ?? true { points.append(p) }
        while points.count > 1, simd_length(points[points.count - 1] - points[0]) < mergeDistance { points.removeLast() }
        return points
    }

    /// The points without those closer than `mergeDistance` to the one kept before them.
    /// The points themselves when none is dropped.
    static func droppingCloseNeighbours(_ points: [SIMD2<Float>]) -> [SIMD2<Float>] {
        if hasNoCloseNeighbours(points, closed: false) { return points }
        var kept: [SIMD2<Float>] = []
        kept.reserveCapacity(points.count)
        for p in points where kept.last.map({ simd_length($0 - p) >= mergeDistance }) ?? true { kept.append(p) }
        return kept
    }

    private static func hasNoCloseNeighbours(_ points: [SIMD2<Float>], closed: Bool) -> Bool {
        guard points.count > 1 else { return true }
        for i in 1..<points.count where simd_length(points[i - 1] - points[i]) < mergeDistance { return false }
        return !closed || simd_length(points[points.count - 1] - points[0]) >= mergeDistance
    }

    /// The ring with near-duplicate neighbours merged and collinear points removed, turned so that its
    /// signed area is positive, and that area. Shares the storage of `polygon` when nothing changes.
    static func cleanedPositive(_ polygon: [SIMD2<Float>]) -> (ring: [SIMD2<Float>], area: Float) {
        var ring = mergingNeighbours(polygon)
        removeCollinear(&ring)
        let area = signedArea(ring)
        if area < 0 { ring.reverse() }
        return (ring, abs(area))
    }

    /// Removes collinear points in whole passes round the ring: a pass drops every point collinear with
    /// the last point kept and the point after it. Passes repeat until one drops nothing.
    private static func removeCollinear(_ ring: inout [SIMD2<Float>]) {
        var dropped = true
        while dropped, ring.count >= 3 {
            dropped = false
            let n = ring.count
            let last = ring[n - 1]
            var kept = 0
            for i in 0..<n {
                let p = ring[i]
                let before = kept > 0 ? ring[kept - 1] : last
                let after = i + 1 < n ? ring[i + 1] : ring[0]
                if abs(cross(before, p, after)) < 1e-6 {
                    dropped = true
                } else {
                    if kept != i { ring[kept] = p }
                    kept += 1
                }
            }
            if kept < n { ring.removeLast(n - kept) }
        }
    }

    /// Absolute area of a polygon.
    static func area(of polygon: [SIMD2<Float>]) -> Float {
        abs(signedArea(polygon))
    }

    private static func signedArea(_ polygon: [SIMD2<Float>]) -> Float {
        guard polygon.count >= 3 else { return 0 }
        var sum: Float = 0
        for i in polygon.indices {
            let a = polygon[i], b = polygon[i + 1 < polygon.count ? i + 1 : 0]
            sum += a.x * b.y - b.x * a.y
        }
        return sum / 2
    }

    static func cross(_ o: SIMD2<Float>, _ a: SIMD2<Float>, _ b: SIMD2<Float>) -> Float {
        (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x)
    }

    /// Whether every corner of the ring turns the same way as its positive signed area.
    static func isConvex(_ ring: [SIMD2<Float>]) -> Bool {
        let n = ring.count
        var before = ring[n - 1]
        for i in 0..<n {
            let after = ring[i + 1 < n ? i + 1 : 0]
            guard cross(before, ring[i], after) > 0 else { return false }
            before = ring[i]
        }
        return true
    }
}
