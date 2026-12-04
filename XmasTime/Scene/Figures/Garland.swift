import CoreGraphics
import Foundation
import simd

nonisolated struct Bulb: Equatable {
    /// The point on the wire the bulb hangs from.
    var center: SIMD2<Float>
    var index: Int
    var pointsUp: Bool
}

nonisolated struct GarlandShapes {
    var wire: [ShapeVertex]
    var glow: [ShapeVertex]
}

/// The string of lights along the top edge: a wire sagging between anchors, bulbs on it,
/// and the glow around each bulb. Points, origin top-left, y grows downward.
nonisolated enum Garland {
    /// Units between anchors.
    static let span: Float = 78
    /// Units.
    static let liftRadius: Float = 95
    /// The most spans the garland is split into, however low the overlay.
    static let maxSpans = 64
    /// A span lifted above this hangs its bulbs upward.
    private static let upThreshold: Float = 0.55
    private static let bulbParameters: [Float] = [1.0 / 6, 0.5, 5.0 / 6]

    static func anchors(layout: SceneLayout) -> [SIMD2<Float>] {
        let u = layout.unit
        guard u > 0, layout.size.x > 0 else { return [] }
        let n = min(maxSpans, max(1, Int((layout.size.x / (span * u)).rounded())))
        return (0...n).map { SIMD2<Float>(layout.size.x * Float($0) / Float(n), 0) }
    }

    static func liftTargets(layout: SceneLayout, cursor: SIMD2<Float>?) -> [Float] {
        let a = anchors(layout: layout)
        guard a.count >= 2 else { return [] }
        let u = layout.unit
        return (0..<(a.count - 1)).map { i in
            guard let cursor else { return 0 }
            let mid = SIMD2<Float>((a[i].x + a[i + 1].x) / 2, 12 * u)
            return min(max(1 - simd_distance(cursor, mid) / (liftRadius * u), 0), 1)
        }
    }

    static func segment(_ i: Int, layout: SceneLayout, time: Double, wind: Float, lift: Float)
        -> (from: SIMD2<Float>, control: SIMD2<Float>, to: SIMD2<Float>) {
        let a = anchors(layout: layout)
        guard i >= 0, i + 1 < a.count else { return (.zero, .zero, .zero) }
        return segment(i, from: a[i], to: a[i + 1], unit: layout.unit, time: time, wind: wind, lift: lift, still: false)
    }

    /// A `still` span neither bobs nor sways, whatever `time` and `wind` say; only its lift moves it.
    private static func segment(_ i: Int, from: SIMD2<Float>, to: SIMD2<Float>, unit u: Float,
                                time: Double, wind: Float, lift: Float, still: Bool)
        -> (from: SIMD2<Float>, control: SIMD2<Float>, to: SIMD2<Float>) {
        let mid = (from + to) / 2
        let bob = still ? 0 : 2 * sin(1.1 * time + 1.7 * Double(i))
        let sag = Float(13 + bob) * u * (1 - 2.1 * lift)
        let sway = still ? 0 : (wind * 0.12 + Float(2.5 * sin(1.6 * time + Double(i)))) * u
        return (from, SIMD2<Float>(mid.x + 2 * sway, mid.y + 2 * sag), to)
    }

    static func bulbs(layout: SceneLayout, time: Double, wind: Float, lifts: [Float], still: Bool = false) -> [Bulb] {
        let a = anchors(layout: layout)
        guard a.count >= 2 else { return [] }
        var result: [Bulb] = []
        result.reserveCapacity((a.count - 1) * 3)
        for i in 0..<(a.count - 1) {
            let lift = i < lifts.count ? lifts[i] : 0
            let s = segment(i, from: a[i], to: a[i + 1], unit: layout.unit, time: time, wind: wind, lift: lift, still: still)
            for (k, t) in bulbParameters.enumerated() {
                let r = 1 - t
                let p = (r * r) * s.from + (2 * r * t) * s.control + (t * t) * s.to
                result.append(Bulb(center: p, index: i * 3 + k, pointsUp: lift > upThreshold))
            }
        }
        return result
    }

    /// A `still` garland hangs without swaying, whatever `time` and `wind` say; its lights still follow `time`.
    static func shapes(layout: SceneLayout, time: Double, wind: Float, lifts: [Float],
                       lights: LightSettings, look: GarlandLook, still: Bool = false) -> GarlandShapes {
        var shapes = GarlandShapes(wire: [], glow: [])
        append(layout: layout, time: time, wind: wind, lifts: lifts, lights: lights, look: look, still: still,
               wire: &shapes.wire, glow: &shapes.glow)
        return shapes
    }

    /// Appends what `shapes(layout:time:wind:lifts:lights:look:still:)` returns to `wire` and `glow`.
    static func append(layout: SceneLayout, time: Double, wind: Float, lifts: [Float], lights: LightSettings, look: GarlandLook,
                       still: Bool = false, wire: inout [ShapeVertex], glow: inout [ShapeVertex]) {
        let a = anchors(layout: layout)
        guard a.count >= 2 else { return }
        let u = layout.unit
        let wirePaint = Paint.solid(look.wire)

        for i in 0..<(a.count - 1) {
            let lift = i < lifts.count ? lifts[i] : 0
            let s = segment(i, from: a[i], to: a[i + 1], unit: u, time: time, wind: wind, lift: lift, still: still)
            ShapeMesh.stroke(ShapeMesh.curve(from: s.from, control: s.control, to: s.to, steps: 12),
                             width: 1.7 * u, paint: wirePaint, into: &wire)
        }

        for bulb in bulbs(layout: layout, time: time, wind: wind, lifts: lifts, still: still) {
            let b = lights.brightness(index: bulb.index, time: time)
            let c = lights.color(index: bulb.index)
            let direction: Float = bulb.pointsUp ? -1 : 1
            let p = bulb.center

            let halfWidth = 1.6 * u
            let y0 = p.y, y1 = p.y + direction * 3.4 * u
            ShapeMesh.fill([SIMD2(p.x - halfWidth, y0), SIMD2(p.x + halfWidth, y0),
                            SIMD2(p.x + halfWidth, y1), SIMD2(p.x - halfWidth, y1)], paint: wirePaint, into: &wire)

            let glassCenter = SIMD2<Float>(p.x, p.y + direction * look.drop)
            appendBulbGlass(to: &wire, at: glassCenter, glass: look.glass, highlight: look.highlight, flipped: bulb.pointsUp,
                            color: c, brightness: b)
            appendBulbGlow(to: &glow, center: glassCenter, radius: (9 + 15 * b) * u, color: c, brightness: b)
        }
    }

    /// A bulb's glass at `center`: `glass` flipped top to bottom when `flipped` and painted the colour already laid over
    /// the dark base, then `highlight`, never flipped, in white.
    static func appendBulbGlass(to vertices: inout [ShapeVertex], at center: SIMD2<Float>, glass: [ShapeVertex],
                                highlight: [ShapeVertex], flipped: Bool, color c: SIMD3<Float>, brightness b: Float) {
        let base = SIMD3<Float>(45, 48, 60) / 255
        let a = 0.3 + 0.7 * b
        let alpha = a + 0.9 * (1 - a)
        let rgb = (c * a + base * 0.9 * (1 - a)) / alpha
        ShapeVertex.append(glass, movedBy: center, flipped: flipped, color: SIMD4(rgb.x, rgb.y, rgb.z, alpha), into: &vertices)
        ShapeVertex.append(highlight, movedBy: center, flipped: false, color: SIMD4(1, 1, 1, 0.55 * b), into: &vertices)
    }

    /// The glow around a bulb: a radial disc fading from the bulb's colour to nothing. Skipped for a radius of 0.
    static func appendBulbGlow(to vertices: inout [ShapeVertex], center: SIMD2<Float>, radius: Float,
                               color c: SIMD3<Float>, brightness b: Float) {
        ShapeMesh.fan(center: center, radius: radius, segments: 16,
                      paint: .radial(center: center, radius: radius,
                                     inner: SIMD4<Float>(c.x, c.y, c.z, 0.55 * b),
                                     outer: SIMD4<Float>(c.x, c.y, c.z, 0)),
                      into: &vertices)
    }
}
