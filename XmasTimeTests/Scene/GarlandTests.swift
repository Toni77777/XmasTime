import simd
import Testing
@testable import XmasTime

private let layout = SceneLayout(size: SIMD2(1512, 864))
private let u: Float = 864.0 / 690
private let meshes = ThemeMeshes(theme: .classic, unit: layout.unit)

@Test func anchorsSpanTheWholeWidth() {
    let a = Garland.anchors(layout: layout)
    #expect(a.count == 16 && a.first == SIMD2(0, 0) && a.last == SIMD2(1512, 0))          // 1512 / (78 * 1.252) = 15.5 -> 15 segments
    #expect(zip(a, a.dropFirst()).allSatisfy { abs(($1.x - $0.x) - 1512.0 / 15) < 0.01 })
    #expect(Garland.anchors(layout: SceneLayout(size: .zero)).isEmpty)
    #expect(Garland.anchors(layout: SceneLayout(size: SIMD2(60, 864))).count == 2)
}
@Test func theWireSagsAndTheBulbsHangBelowIt() {
    let s = Garland.segment(3, layout: layout, time: 0, wind: 0, lift: 0)
    #expect(s.control.y > 20 * u && s.control.y < 32 * u && s.from.y == 0 && s.to.y == 0)
    let bulbs = Garland.bulbs(layout: layout, time: 0, wind: 0, lifts: [])
    #expect(bulbs.count == 45 && bulbs.map(\.index) == Array(0..<45))
    #expect(bulbs.allSatisfy { $0.center.y > 0 && $0.center.y < 16 * u && $0.pointsUp == false })
    #expect(bulbs[1].center.y > bulbs[0].center.y)                                         // the middle of a span hangs lowest
}
@Test func windPushesTheWireSideways() {
    let calm = Garland.segment(3, layout: layout, time: 0, wind: 0, lift: 0)
    #expect(Garland.segment(3, layout: layout, time: 0, wind: 60, lift: 0).control.x > calm.control.x + 10)
    #expect(Garland.segment(3, layout: layout, time: 0, wind: -60, lift: 0).control.x < calm.control.x - 10)
}
@Test func thePointerLiftsTheNearestSpan() {
    let a = Garland.anchors(layout: layout), mid = (a[3] + a[4]) / 2
    let targets = Garland.liftTargets(layout: layout, cursor: SIMD2(mid.x, 12 * u))
    #expect(targets.count == 15 && targets[3] == 1 && targets[2] > 0 && targets[2] < 0.3 && targets[10] == 0)
    #expect(Garland.liftTargets(layout: layout, cursor: nil) == Array(repeating: 0, count: 15))
    let lifted = Garland.segment(3, layout: layout, time: 0, wind: 0, lift: 1)
    #expect(lifted.control.y < 0)                                                          // above the anchors: out of the way
    var lifts = [Float](repeating: 0, count: 15); lifts[3] = 1
    let bulbs = Garland.bulbs(layout: layout, time: 0, wind: 0, lifts: lifts)
    #expect(bulbs[10].pointsUp && bulbs[10].center.y < 0 && bulbs[13].pointsUp == false)   // bulbs 9, 10, 11 belong to span 3
}
@Test func shapesAreBuiltForEveryBulb() {
    let lifts = [Float](repeating: 0, count: 15)
    let dark = Garland.shapes(layout: layout, time: 3, wind: 20, lifts: lifts, lights: LightSettings(), look: meshes.garlandLook(isDark: true))
    let light = Garland.shapes(layout: layout, time: 3, wind: 20, lifts: lifts, lights: LightSettings(), look: meshes.garlandLook(isDark: false))
    #expect(!dark.wire.isEmpty && !dark.glow.isEmpty && dark.wire.count == light.wire.count)
    #expect(dark.wire[0].colorA == SIMD4<Float>.rgb(0x16301F) && light.wire[0].colorA == SIMD4<Float>.rgb(0x2C4A3A))
    #expect(dark.glow.count == 45 * 3 * 16)                                                        // 45 fans of 16 segments
    #expect(dark.glow.allSatisfy { $0.kind == 2 && $0.colorB == .zero })
    #expect(dark.wire.allSatisfy { $0.position.y > -8 * u && $0.position.y < 40 * u })
    #expect(Garland.shapes(layout: SceneLayout(size: .zero), time: 0, wind: 0, lifts: [], lights: LightSettings(), look: meshes.garlandLook(isDark: true)).wire.isEmpty)
}

@Test func aBulbIsOneGlassAndOneHighlight() {
    var v: [ShapeVertex] = []
    Garland.appendBulbGlass(to: &v, at: SIMD2(50, 50), glass: meshes.bulbs.glass, highlight: meshes.bulbs.highlight, flipped: false, color: SIMD3(1, 0, 0), brightness: 1)
    #expect(v.count == (3 * 14 + 6 * 16) + (3 * 6 + 6 * 8))
    #expect(v[0].colorA == SIMD4<Float>(1, 0, 0, 1))                                          // at full brightness the colour hides the base
    v = []
    Garland.appendBulbGlass(to: &v, at: SIMD2(50, 50), glass: meshes.bulbs.glass, highlight: meshes.bulbs.highlight, flipped: false, color: SIMD3(1, 0, 0), brightness: 0)
    let a: Float = 0.3, alpha = a + 0.9 * (1 - a)
    #expect(abs(v[0].colorA.w - alpha) < 0.0001)
    #expect(abs(v[0].colorA.x - (a + 45.0 / 255 * 0.9 * (1 - a))) < 0.0001)                    // premultiplied red: colour * a + base * 0.9 * (1 - a)
}
@Test func appendingAGarlandKeepsWhatIsThere() {
    let lifts = [Float](repeating: 0, count: 15), lights = LightSettings()
    let whole = Garland.shapes(layout: layout, time: 2, wind: 5, lifts: lifts, lights: lights, look: meshes.garlandLook(isDark: false))
    var wire = Array(whole.wire.prefix(3)), glow = Array(whole.glow.prefix(3))
    Garland.append(layout: layout, time: 2, wind: 5, lifts: lifts, lights: lights, look: meshes.garlandLook(isDark: false), wire: &wire, glow: &glow)
    #expect(wire == Array(whole.wire.prefix(3)) + whole.wire && glow == Array(whole.glow.prefix(3)) + whole.glow)
}
@Test func aVeryLowOverlayKeepsTheSpanCountBounded() {
    #expect(Garland.anchors(layout: SceneLayout(size: SIMD2(1512, 10))).count == 65)
}
@Test func aStillGarlandDoesNotSway() {
    let layout = SceneLayout(size: SIMD2(1512, 945))
    func bulbs(_ time: Double, wind: Float, still: Bool) -> [SIMD2<Float>] {
        Garland.bulbs(layout: layout, time: time, wind: wind, lifts: [], still: still).map(\.center)
    }
    #expect(bulbs(0, wind: 0, still: true) == bulbs(3.7, wind: 20, still: true) && bulbs(0, wind: 0, still: false) != bulbs(3.7, wind: 20, still: false))
    let early = Garland.shapes(layout: layout, time: 0, wind: 0, lifts: [], lights: LightSettings(), look: meshes.garlandLook(isDark: false), still: true)
    let late = Garland.shapes(layout: layout, time: 3.7, wind: 20, lifts: [], lights: LightSettings(), look: meshes.garlandLook(isDark: false), still: true)
    #expect(early.glow != late.glow)                                                          // the lights keep their pattern
}
@Test func anIciclePointsAwayFromTheWireWhicheverWayItHangs() {
    let layout = SceneLayout(size: SIMD2(1512, 945)), look = ThemeMeshes(theme: .frost, unit: layout.unit).garlandLook(isDark: false)
    let hanging = [Float](repeating: 0, count: Garland.anchors(layout: layout).count - 1)
    var lifted = hanging; lifted[3] = 1
    /// How far bulb 10's glass (the middle of span 3) reaches below its centre, less how far above.
    func reachDown(_ lifts: [Float]) -> Float {
        let bulbs = Garland.bulbs(layout: layout, time: 0, wind: 0, lifts: lifts, still: true)
        let wire = Garland.shapes(layout: layout, time: 0, wind: 0, lifts: lifts, lights: LightSettings(), look: look, still: true).wire
        let block = 30 + look.glass.count + look.highlight.count                                    // after the spans, each bulb's socket (a quad), glass and highlight
        let start = wire.count - (bulbs.count - 10) * block + 30
        let glass = wire[start..<(start + look.glass.count)].map(\.position.y)
        let center = bulbs[10].center.y + (bulbs[10].pointsUp ? -look.drop : look.drop)
        return (glass.max() ?? 0) - center - (center - (glass.min() ?? 0))
    }
    #expect(Garland.bulbs(layout: layout, time: 0, wind: 0, lifts: lifted)[10].pointsUp)
    #expect(reachDown(hanging) > layout.unit && reachDown(lifted) < -layout.unit)               // the point is 7 units from the centre, the round top 5.4
}
