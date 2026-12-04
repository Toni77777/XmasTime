import CoreGraphics
import simd

/// Turns outlines into triangles: fanned or ear-clipped interiors with a one-point soft edge, strokes whose gentle
/// turns are mitered and whose sharp turns and ends get round dots, and the curve helpers the figures are built from.
/// Points, origin top-left.
nonisolated enum ShapeMesh {
    /// Width of the soft edge, points.
    static let fringe: Float = 1

    /// Interior triangles of a simple polygon without holes, in either winding. A convex ring is a fan
    /// around its first point; any other ring is ear-clipped, falling back to a fan when no ear can be found.
    /// Empty for fewer than three points or a vanishing area.
    static func triangulate(_ polygon: [SIMD2<Float>]) -> [SIMD2<Float>] {
        let (ring, area) = cleanedPositive(polygon)
        guard ring.count >= 3, area >= 0.000001 else { return [] }
        var vertex = ShapeVertex(position: .zero, coverage: 1, paint: .solid(.zero))
        var vertices: [ShapeVertex] = []
        vertices.reserveCapacity(3 * (ring.count - 2))
        appendInterior(of: ring, vertex: &vertex, into: &vertices)
        return vertices.map(\.position)
    }

    /// Appends the interior triangles of a cleaned ring with a positive signed area, every vertex with coverage 1.
    private static func appendInterior(of ring: [SIMD2<Float>], vertex v: inout ShapeVertex,
                                       into vertices: inout [ShapeVertex]) {
        if isConvex(ring) {
            for i in 1..<(ring.count - 1) {
                put(ring[0], 1, &v, &vertices)
                put(ring[i], 1, &v, &vertices)
                put(ring[i + 1], 1, &v, &vertices)
            }
            return
        }
        var points = ring
        while points.count > 3 {
            let n = points.count
            var clipped = false
            for i in 0..<n {
                let a = points[(i + n - 1) % n], b = points[i], c = points[(i + 1) % n]
                guard cross(a, b, c) > 0 else { continue }
                var blocked = false
                for p in points where p != a && p != b && p != c
                    && cross(a, b, p) >= 0 && cross(b, c, p) >= 0 && cross(c, a, p) >= 0 {
                    blocked = true
                    break
                }
                if blocked { continue }
                put(a, 1, &v, &vertices)
                put(b, 1, &v, &vertices)
                put(c, 1, &v, &vertices)
                points.remove(at: i)
                clipped = true
                break
            }
            if !clipped {
                for i in 1..<(points.count - 1) {
                    put(points[0], 1, &v, &vertices)
                    put(points[i], 1, &v, &vertices)
                    put(points[i + 1], 1, &v, &vertices)
                }
                return
            }
        }
        for p in points { put(p, 1, &v, &vertices) }
    }

    /// Interior triangles with coverage 1, then a soft edge: for every outline edge two triangles
    /// between the edge (coverage 1) and the edge moved outward by `fringe` (coverage 0).
    static func fill(_ polygon: [SIMD2<Float>], paint: Paint) -> [ShapeVertex] {
        var vertices: [ShapeVertex] = []
        fill(polygon, paint: paint, into: &vertices)
        return vertices
    }

    /// Appends what `fill(_:paint:)` returns.
    static func fill(_ polygon: [SIMD2<Float>], paint: Paint, into vertices: inout [ShapeVertex]) {
        var vertex = ShapeVertex(position: .zero, coverage: 1, paint: paint)
        appendFill(polygon, vertex: &vertex, into: &vertices)
    }

    /// Every subpath of the path, filled.
    static func fill(_ path: CGPath, paint: Paint) -> [ShapeVertex] {
        var vertices: [ShapeVertex] = []
        fill(path, paint: paint, into: &vertices)
        return vertices
    }

    /// Appends what `fill(_:paint:)` returns for the path.
    static func fill(_ path: CGPath, paint: Paint, into vertices: inout [ShapeVertex]) {
        var vertex = ShapeVertex(position: .zero, coverage: 1, paint: paint)
        for ring in polygons(from: path) { appendFill(ring, vertex: &vertex, into: &vertices) }
    }

    /// The fill of one ring, built by changing only the position and coverage of `v`.
    static func appendFill(_ polygon: [SIMD2<Float>], vertex v: inout ShapeVertex,
                           into vertices: inout [ShapeVertex]) {
        let (ring, area) = cleanedPositive(polygon)
        guard ring.count >= 3, area >= 0.000001 else { return }
        let n = ring.count
        reserve(3 * (n - 2) + 6 * n, in: &vertices)
        appendInterior(of: ring, vertex: &v, into: &vertices)

        // With a positive signed area the interior is on the left, so the right-hand normal points out.
        func edgeNormal(_ i: Int) -> SIMD2<Float> {
            let d = ring[i + 1 < n ? i + 1 : 0] - ring[i]
            let length = simd_length(d)
            return length > 0 ? SIMD2<Float>(d.y, -d.x) / length : .zero
        }
        func rim(_ i: Int, _ before: SIMD2<Float>, _ after: SIMD2<Float>) -> SIMD2<Float> {
            let sum = before + after
            let length = simd_length(sum)
            let normal = length > 1e-6 ? sum / length : after
            return ring[i] + normal * fringe
        }
        var normal = edgeNormal(0)
        let firstRim = rim(0, edgeNormal(n - 1), normal)
        var rimA = firstRim
        for i in 0..<n {
            let j = i + 1 < n ? i + 1 : 0
            let rimB: SIMD2<Float>
            if j == 0 {
                rimB = firstRim
            } else {
                let next = edgeNormal(j)
                rimB = rim(j, normal, next)
                normal = next
            }
            put(ring[i], 1, &v, &vertices)
            put(ring[j], 1, &v, &vertices)
            put(rimB, 0, &v, &vertices)
            put(ring[i], 1, &v, &vertices)
            put(rimB, 0, &v, &vertices)
            put(rimA, 0, &v, &vertices)
            rimA = rimB
        }
    }

    /// Triangles from the centre to the ellipse of `segments` points around it, every vertex with coverage 1.
    /// Empty for a radius of 0 or less or fewer than three segments.
    static func fan(center: SIMD2<Float>, radius: Float, segments: Int, paint: Paint) -> [ShapeVertex] {
        var vertices: [ShapeVertex] = []
        fan(center: center, radius: radius, segments: segments, paint: paint, into: &vertices)
        return vertices
    }

    /// Appends what `fan(center:radius:segments:paint:)` returns.
    static func fan(center: SIMD2<Float>, radius: Float, segments: Int, paint: Paint, into vertices: inout [ShapeVertex]) {
        guard radius > 0, segments >= 3 else { return }
        reserve(3 * segments, in: &vertices)
        var v = ShapeVertex(position: center, coverage: 1, paint: paint)
        let radii = SIMD2<Float>(radius, radius)
        let circle = unitCircle(segments)
        let first = ellipsePoint(center: center, radii: radii, k: 0, segments: segments, circle: circle)
        var current = first
        for k in 0..<segments {
            let next = k + 1 < segments
                ? ellipsePoint(center: center, radii: radii, k: k + 1, segments: segments, circle: circle) : first
            put(center, 1, &v, &vertices)
            put(current, 1, &v, &vertices)
            put(next, 1, &v, &vertices)
            current = next
        }
    }

    /// Appends `v` at `position` with `coverage`.
    @inline(__always)
    static func put(_ position: SIMD2<Float>, _ coverage: Float, _ v: inout ShapeVertex,
                    _ vertices: inout [ShapeVertex]) {
        v.position = position
        v.coverage = coverage
        vertices.append(v)
    }

    /// Makes room for `extra` more vertices, at least doubling the capacity when it grows.
    static func reserve(_ extra: Int, in vertices: inout [ShapeVertex]) {
        let needed = vertices.count + extra
        if needed > vertices.capacity { vertices.reserveCapacity(max(needed, 2 * vertices.capacity)) }
    }
}
