import Foundation
import simd

/// The sleigh with three reindeer that crosses the sky: a flat silhouette and a trail of sparks.
/// Points, origin top-left, y grows downward.
nonisolated struct Sleigh {
    private struct Spark {
        var spawnTime: Double
        var spawnProgress: Float
        /// -1...1 across the width of the spawn area.
        var spread: Float
        /// Units below the sleigh's origin.
        var drop: Float
        var age: Float
        var life: Float
    }

    static let duration: Double = 9
    private static let longestSpark: Double = 1.1
    private static let sparksPerSecond: Float = 40

    private let start: Double
    private var random: SeededRandom
    private var lastTime: Double?
    private var sparkDebt: Float = 0
    private var sparks: [Spark] = []

    init(seed: UInt64, start: Double) {
        self.start = start
        random = SeededRandom(seed: seed)
    }

    func progress(at time: Double) -> Float {
        Float(min(max((time - start) / Self.duration, 0), 1))
    }

    /// Once the sleigh is gone and its last spark with it.
    var isFinished: Bool {
        guard let last = lastTime else { return false }
        return last >= start + Self.duration + Self.longestSpark
    }

    /// Lets the sparks age and starts new ones while the sleigh flies. The first call only records the time; a time
    /// before the last one does nothing.
    mutating func step(to time: Double) {
        guard let last = lastTime else {
            lastTime = time
            return
        }
        guard time >= last else { return }
        lastTime = time
        let dt = Float(min(max(time - last, 0), 0.1))
        var kept = 0
        for i in sparks.indices {
            var s = sparks[i]
            s.age += dt
            if s.age <= s.life {
                sparks[kept] = s
                kept += 1
            }
        }
        if kept < sparks.count { sparks.removeLast(sparks.count - kept) }
        guard time >= start, time < start + Self.duration else { return }
        sparkDebt += Self.sparksPerSecond * dt
        let count = Int(sparkDebt)
        sparkDebt -= Float(count)
        sparks.reserveCapacity(sparks.count + count)
        for _ in 0..<count {
            sparks.append(Spark(spawnTime: time, spawnProgress: progress(at: time),
                                spread: Float.random(in: -1...1, using: &random),
                                drop: Float.random(in: -2...8, using: &random), age: 0,
                                life: Float.random(in: 0.5...1.1, using: &random)))
        }
    }

    static func position(progress p: Float, layout: SceneLayout, time: Double) -> SIMD2<Float> {
        let u = layout.unit, w = layout.size.x, h = layout.size.y
        return SIMD2(-170 * u + (w + 340 * u) * p,
                     0.25 * h - sin(Float.pi * p) * 0.08 * h + Float(sin(2 * time)) * 3 * u)
    }

    static func tilt(progress p: Float) -> Float { -cos(Float.pi * p) * 0.13 }

    func append(layout: SceneLayout, time: Double, isDark: Bool,
                silhouette: inout [ShapeVertex], sparks sparkOut: inout [ShapeVertex]) {
        let u = layout.unit
        guard u > 0 else { return }
        let p = progress(at: time)
        appendSilhouette(layout: layout, time: time, progress: p, isDark: isDark, into: &silhouette)
        for s in sparks {
            let k = max(0, 1 - s.age / s.life)
            let origin = Self.position(progress: s.spawnProgress, layout: layout, time: s.spawnTime)
            let at = origin + SIMD2((-22 + 4 * s.spread) * u, (s.drop + 14 * s.age) * u)
            ShapeMesh.fan(center: at, radius: 1.6 * u * k + 0.3, segments: 8,
                          paint: .solid(.rgb(0xFFE18C, alpha: 0.9 * k)), into: &sparkOut)
        }
    }

    // MARK: Silhouette

    private func appendSilhouette(layout: SceneLayout, time: Double, progress p: Float, isDark: Bool,
                                  into out: inout [ShapeVertex]) {
        let u = layout.unit
        let origin = Self.position(progress: p, layout: layout, time: time)
        let angle = Self.tilt(progress: p)
        let c = cos(angle) * u, s = sin(angle) * u
        let paint = Paint.solid(.rgb(isDark ? 0xF6EEDA : 0x27324D))

        func place(_ x: Float, _ y: Float) -> SIMD2<Float> {
            SIMD2(origin.x + x * c - y * s, origin.y + x * s + y * c)
        }
        func line(_ x1: Float, _ y1: Float, _ x2: Float, _ y2: Float, width: Float) {
            ShapeMesh.stroke([place(x1, y1), place(x2, y2)], width: width * u, paint: paint, into: &out)
        }
        func oval(_ x: Float, _ y: Float, _ rx: Float, _ ry: Float, turn: Float = 0) {
            let ring = ShapeMesh.ellipse(center: .zero, radii: SIMD2(rx, ry), segments: 20)
            let ct = cos(turn), st = sin(turn)
            var points: [SIMD2<Float>] = []
            points.reserveCapacity(ring.count)
            for q in ring { points.append(place(x + q.x * ct - q.y * st, y + q.x * st + q.y * ct)) }
            ShapeMesh.fill(points, paint: paint, into: &out)
        }
        func disc(_ x: Float, _ y: Float, _ r: Float) {
            ShapeMesh.fan(center: place(x, y), radius: r * u, segments: 16, paint: paint, into: &out)
        }
        func curve(from a: SIMD2<Float>, control b: SIMD2<Float>, to d: SIMD2<Float>) -> [SIMD2<Float>] {
            var points = ShapeMesh.curve(from: a, control: b, to: d, steps: 8)
            for i in points.indices { points[i] = place(points[i].x, points[i].y) }
            return points
        }

        line(16, -3, 104, -1, width: 1.3)

        for k in 0..<3 {
            let rx = 40 + 31 * Float(k)
            oval(rx, 0, 11, 4.6)
            line(rx + 8, -2, rx + 13, -9, width: 3)
            oval(rx + 15.5, -10.5, 4.2, 2.7, turn: 0.2)
            line(rx + 13.5, -12.5, rx + 11, -19, width: 1.1)
            line(rx + 12.3, -16, rx + 9, -17, width: 1.1)
            line(rx + 14.5, -12.5, rx + 16.5, -19, width: 1.1)
            line(rx + 15.6, -16, rx + 19, -17.5, width: 1.1)
            let phase = Float(10 * time) + 1.3 * Float(k)
            let a1 = 0.7 * sin(phase), a2 = 0.7 * sin(phase + 2.4)
            let legs: [(x: Float, a: Float)] = [(rx + 7, a1), (rx + 5, a2), (rx - 7, -a1), (rx - 5, -a2)]
            for leg in legs {
                line(leg.x, 3, leg.x - 9 * sin(leg.a), 3 + 9 * cos(leg.a), width: 1.7)
            }
        }

        var body: [SIMD2<Float>] = [place(-20, -10), place(-20, 3), place(10, 3)]
        body += curve(from: SIMD2(10, 3), control: SIMD2(19, 3), to: SIMD2(19, -8))
        body.append(place(13, -8))
        body += curve(from: SIMD2(13, -8), control: SIMD2(13, -3), to: SIMD2(6, -3))
        body.append(place(-11, -3))
        body.append(place(-11, -10))
        ShapeMesh.fill(body, paint: paint, into: &out)

        var runner = [place(-22, 8.5)]
        runner += curve(from: SIMD2(12, 8.5), control: SIMD2(22, 8.5), to: SIMD2(22, 0))
        ShapeMesh.stroke(runner, width: 1.4 * u, paint: paint, into: &out)
        line(-12, 3, -12, 8.5, width: 1.4)
        line(6, 3, 6, 8.5, width: 1.4)

        disc(-3, -8, 5.5)
        disc(-14, -11, 6)
        disc(-12.5, -19, 3.3)
        ShapeMesh.fill([place(-15.5, -20.5), place(-19, -27), place(-10, -21.5)], paint: paint, into: &out)
    }
}
