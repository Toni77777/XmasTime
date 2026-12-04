import simd

nonisolated extension ShapeMesh {
    /// How a stroke meets one of its points: the offset direction for the piece arriving there and the
    /// piece leaving it, and whether the point needs a round dot.
    private struct Join {
        var arriving: SIMD2<Float>
        var leaving: SIMD2<Float>
        var needsDot: Bool
    }

    /// A polyline of the given width with round joins and caps. One point is a dot. Points closer than
    /// 0.001 to the one before are dropped. An open stroke has a dot at both ends; a closed one also has
    /// the piece from the last point back to the first and no end dots. At any other point a turn below
    /// 60 degrees is a miter shared by both pieces, unless a piece meeting there is too short for the inner
    /// side of the miter; every other point gets a round dot. A width that is not finite draws nothing.
    static func stroke(_ points: [SIMD2<Float>], width: Float, paint: Paint, closed: Bool = false) -> [ShapeVertex] {
        var vertices: [ShapeVertex] = []
        stroke(points, width: width, paint: paint, closed: closed, into: &vertices)
        return vertices
    }

    /// Appends what `stroke(_:width:paint:closed:)` returns.
    static func stroke(_ points: [SIMD2<Float>], width: Float, paint: Paint, closed: Bool = false,
                       into vertices: inout [ShapeVertex]) {
        guard !points.isEmpty, width > 0, width.isFinite else { return }
        let ring = closed ? mergingNeighbours(points) : droppingCloseNeighbours(points)
        let isClosed = closed && ring.count >= 3
        let n = ring.count
        let half = width / 2
        let pieces = isClosed ? n : n - 1

        var joins: [Join] = []
        joins.reserveCapacity(n)
        var dots = 0
        for i in 0..<n {
            let j = join(ring, at: i, closed: isClosed, half: half)
            if j.needsDot { dots += 1 }
            joins.append(j)
        }
        reserve(18 * max(pieces, 0) + (3 * 8 + 6 * 10) * dots, in: &vertices)
        var v = ShapeVertex(position: .zero, coverage: 1, paint: paint)

        for i in 0..<max(pieces, 0) {
            let j = i + 1 < n ? i + 1 : 0
            let a = ring[i], b = ring[j]
            let na = joins[i].leaving, nb = joins[j].arriving
            appendPiece(from: a, to: b, normalAtFrom: na, normalAtTo: nb, half: half, vertex: &v, into: &vertices)
        }
        guard dots > 0 else { return }
        // One outline reused for every dot.
        var dot: [SIMD2<Float>] = []
        dot.reserveCapacity(10)
        let radii = SIMD2<Float>(half, half)
        let circle = unitCircle(10)
        for i in 0..<n where joins[i].needsDot {
            dot.removeAll(keepingCapacity: true)
            for k in 0..<10 { dot.append(ellipsePoint(center: ring[i], radii: radii, k: k, segments: 10, circle: circle)) }
            appendFill(dot, vertex: &v, into: &vertices)
        }
    }

    /// One stroke piece between `a` and `b`: a core quad and a soft edge on each long side, 18 vertices. The
    /// normals give the offset direction at each end, so neighbouring pieces can share a miter.
    private static func appendPiece(from a: SIMD2<Float>, to b: SIMD2<Float>, normalAtFrom na: SIMD2<Float>,
                                    normalAtTo nb: SIMD2<Float>, half: Float, vertex v: inout ShapeVertex,
                                    into vertices: inout [ShapeVertex]) {
        let aPlus = a + na * half, bPlus = b + nb * half
        let aMinus = a - na * half, bMinus = b - nb * half
        let outA = na * (half + fringe), outB = nb * (half + fringe)
        put(aPlus, 1, &v, &vertices); put(bPlus, 1, &v, &vertices); put(bMinus, 1, &v, &vertices)
        put(aPlus, 1, &v, &vertices); put(bMinus, 1, &v, &vertices); put(aMinus, 1, &v, &vertices)
        put(aPlus, 1, &v, &vertices); put(bPlus, 1, &v, &vertices); put(b + outB, 0, &v, &vertices)
        put(aPlus, 1, &v, &vertices); put(b + outB, 0, &v, &vertices); put(a + outA, 0, &v, &vertices)
        put(aMinus, 1, &v, &vertices); put(bMinus, 1, &v, &vertices); put(b - outB, 0, &v, &vertices)
        put(aMinus, 1, &v, &vertices); put(b - outB, 0, &v, &vertices); put(a - outA, 0, &v, &vertices)
    }

    /// One stroke piece with a soft edge on both long sides and no end dots: 18 vertices; nothing when the ends
    /// coincide or the width is not a positive finite number.
    static func streak(from: SIMD2<Float>, to: SIMD2<Float>, width: Float, paint: Paint) -> [ShapeVertex] {
        var vertices: [ShapeVertex] = []
        streak(from: from, to: to, width: width, paint: paint, into: &vertices)
        return vertices
    }

    /// Appends what `streak(from:to:width:paint:)` returns.
    static func streak(from: SIMD2<Float>, to: SIMD2<Float>, width: Float, paint: Paint,
                       into vertices: inout [ShapeVertex]) {
        guard width > 0, width.isFinite else { return }
        let length = simd_length(to - from)
        guard length >= mergeDistance, length.isFinite else { return }
        let d = (to - from) / length
        let normal = SIMD2<Float>(-d.y, d.x)
        reserve(18, in: &vertices)
        var v = ShapeVertex(position: .zero, coverage: 1, paint: paint)
        appendPiece(from: from, to: to, normalAtFrom: normal, normalAtTo: normal, half: width / 2, vertex: &v, into: &vertices)
    }

    private static func join(_ ring: [SIMD2<Float>], at i: Int, closed: Bool, half: Float) -> Join {
        let n = ring.count
        let hasBefore = closed || i > 0, hasAfter = closed || i < n - 1
        guard hasBefore || hasAfter else { return Join(arriving: .zero, leaving: .zero, needsDot: true) }
        guard hasBefore, hasAfter else {
            let k = hasAfter ? i : i - 1
            let d = simd_normalize(ring[k + 1] - ring[k])
            let normal = SIMD2<Float>(-d.y, d.x)
            return Join(arriving: normal, leaving: normal, needsDot: true)
        }
        let before = i > 0 ? i - 1 : n - 1, after = i + 1 < n ? i + 1 : 0
        let e0 = ring[i] - ring[before], e1 = ring[after] - ring[i]
        let d0 = simd_normalize(e0), d1 = simd_normalize(e1)
        let n0 = SIMD2<Float>(-d0.y, d0.x), n1 = SIMD2<Float>(-d1.y, d1.x)
        let turn = simd_dot(d0, d1)
        if turn > 0.5 {
            // Shorter pieces would let the inner side of the miter fold over them.
            let shortest = 2 * (half + fringe) * abs(d0.x * d1.y - d0.y * d1.x) / (1 + turn)
            if simd_length(e0) > shortest, simd_length(e1) > shortest {
                let miter = (n0 + n1) / (1 + simd_dot(n0, n1))
                return Join(arriving: miter, leaving: miter, needsDot: false)
            }
        }
        return Join(arriving: n0, leaving: n1, needsDot: true)
    }
}
