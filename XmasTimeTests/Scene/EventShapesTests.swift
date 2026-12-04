import simd
import Testing
@testable import XmasTime

private let layout = SceneLayout(size: SIMD2(1512, 945))
private let u: Float = 945.0 / 690
private func run(_ seed: UInt64, until end: Double, from start: Double = 10, duration: Double = 15) -> Fireworks {
    var f = Fireworks(seed: seed, start: start, duration: duration, size: layout.size)
    var t = start - 1
    while t < end { t += 1.0 / 60; f.step(to: t) }
    return f
}

@Test func theFlareRisesAndFades() {
    #expect(StarFlare.envelope(age: -0.1) == 0 && StarFlare.envelope(age: 0) == 0 && StarFlare.envelope(age: 3.5) < 0.001 && StarFlare.envelope(age: 4) == 0)
    #expect(abs(StarFlare.envelope(age: 1.75) - 1) < 0.001)
    var mid: [ShapeVertex] = [], none: [ShapeVertex] = []
    StarFlare.append(center: SIMD2(100, 100), unit: u, age: 1.75, into: &mid)
    StarFlare.append(center: SIMD2(100, 100), unit: u, age: 5, into: &none)
    #expect(none.isEmpty && !mid.isEmpty)
    let reach = mid.map { simd_distance($0.position, SIMD2(100, 100)) }.max()!
    #expect(reach > 199 * u && reach < 201 * u + 2)
}
@Test func fireworksAreRepeatable() {
    var a: [ShapeVertex] = [], b: [ShapeVertex] = [], c: [ShapeVertex] = []
    run(3, until: 14).append(unit: u, isDark: true, into: &a)
    run(3, until: 14).append(unit: u, isDark: true, into: &b)
    run(4, until: 14).append(unit: u, isDark: true, into: &c)
    #expect(!a.isEmpty && a == b && c != a)
}
@Test func nothingBurstsBeforeTheStart() {
    var v: [ShapeVertex] = []; run(3, until: 9.9).append(unit: u, isDark: true, into: &v)
    #expect(v.isEmpty)
}
@Test func burstsKeepComingForTheWholeShow() {
    let f = run(3, until: 25)
    #expect(f.burstsLaunched >= 17 && f.burstsLaunched <= 43 && !f.isFinished)
    #expect(run(3, until: 26.9).isFinished)
}
@Test func sparksFall() {
    func firstBurst(_ f: Fireworks) -> [Fireworks.Particle] { f.particles.filter { $0.burst == 0 } }
    let early = firstBurst(run(3, until: 10.2)), late = firstBurst(run(3, until: 11.0))
    #expect(early.count == Fireworks.particlesPerBurst && late.count == early.count)
    #expect(late.map(\.position.y).reduce(0, +) > early.map(\.position.y).reduce(0, +))
}
@Test func fireworksFollowTheAppearance() {
    var dark: [ShapeVertex] = [], light: [ShapeVertex] = []
    run(3, until: 11).append(unit: u, isDark: true, into: &dark)
    run(3, until: 11).append(unit: u, isDark: false, into: &light)
    func brightest(_ v: [ShapeVertex]) -> Float {
        v.filter { $0.coverage == 1 && $0.colorA.w > 0.01 }.map { max($0.colorA.x, $0.colorA.y, $0.colorA.z) / $0.colorA.w }.max()!
    }
    #expect(dark.count == light.count && brightest(light) < brightest(dark) - 0.05)
}

@Test func theSleighCrossesTheTopThird() {
    let start = Sleigh.position(progress: 0, layout: layout, time: 0), end = Sleigh.position(progress: 1, layout: layout, time: 0)
    #expect(abs(start.x + 170 * u) < 0.01 && abs(end.x - (1512 + 170 * u)) < 0.01)
    stride(from: Float(0), through: 1, by: 0.05).forEach { p in
        let y = Sleigh.position(progress: p, layout: layout, time: Double(p) * 9).y
        #expect(y > 945 * 0.17 - 3 * u - 0.01 && y < 945 / 3)
    }
    #expect(abs(Sleigh.tilt(progress: 0) + 0.13) < 0.0001 && abs(Sleigh.tilt(progress: 0.5)) < 0.0001)
}
@Test func theSleighFliesNineSecondsAndLeavesSparks() {
    var s = Sleigh(seed: 2, start: 100)
    var t = 100.0
    while t < 104.5 { t += 1.0 / 60; s.step(to: t) }
    #expect(!s.isFinished && abs(s.progress(at: t) - 0.5) < 0.01)
    var silhouette: [ShapeVertex] = [], sparks: [ShapeVertex] = []
    s.append(layout: layout, time: t, isDark: false, silhouette: &silhouette, sparks: &sparks)
    let p = Sleigh.position(progress: s.progress(at: t), layout: layout, time: t)
    #expect(!silhouette.isEmpty && !sparks.isEmpty && silhouette.allSatisfy { simd_distance($0.position, p) < 130 * u })
    while t < 110.2 { t += 1.0 / 60; s.step(to: t) }
    #expect(s.isFinished)
}
@Test func theSleighIsDarkOnLightAndLightOnDark() {
    var s = Sleigh(seed: 2, start: 0); s.step(to: 4)
    var light: [ShapeVertex] = [], dark: [ShapeVertex] = [], sparks: [ShapeVertex] = []
    s.append(layout: layout, time: 4, isDark: false, silhouette: &light, sparks: &sparks)
    s.append(layout: layout, time: 4, isDark: true, silhouette: &dark, sparks: &sparks)
    #expect(light.allSatisfy { $0.colorA == SIMD4<Float>.rgb(0x27324D) } && dark.allSatisfy { $0.colorA == SIMD4<Float>.rgb(0xF6EEDA) })
}
@Test func theBubbleFadesInAndOut() {
    #expect(Bubble.opacity(age: -1) == 0 && Bubble.opacity(age: 0) == 0 && abs(Bubble.opacity(age: 0.2) - 0.5) < 0.0001)
    #expect(Bubble.opacity(age: 1) == 1 && abs(Bubble.opacity(age: 8.8) - 0.5) < 0.0001 && Bubble.opacity(age: 9) == 0 && Bubble.opacity(age: 12) == 0)
}
@Test func theBubbleFloatsAboveTheSnowman() {
    let head = Snowman.body(layout: layout, drift: Drift(width: 1512, seed: 1)).head
    let b = Bubble.frame(layout: layout, head: head)
    #expect(abs(b.origin.x - (1512 - 170 * u)) < 0.01 && abs(b.size.x - 164 * u) < 0.01 && abs(b.size.y - 60 * u) < 0.01)
    #expect(abs(b.origin.y + b.size.y - (head.y - 69 * u)) < 0.01 && b.origin.y > 0)
    #expect(b.tail.count == 3 && abs(b.tail[1].y - (head.y - 51 * u)) < 0.01 && abs(b.tail[1].x - (layout.snowmanX + 6 * u)) < 0.01)
}
@Test func theBubbleHasAnOutline() {
    let head = Snowman.body(layout: layout, drift: Drift(width: 1512, seed: 1)).head
    var v: [ShapeVertex] = [], faded: [ShapeVertex] = []
    Bubble.append(layout: layout, head: head, opacity: 1, into: &v)
    Bubble.append(layout: layout, head: head, opacity: 0, into: &faded)
    let outline = ShapeVertex(position: .zero, coverage: 1, paint: .solid(ScenePaths.snowOutline)).colorA
    #expect(v.contains { $0.colorA == outline } && v.contains { abs($0.colorA.w - 0.96) < 0.001 } && faded.isEmpty)
    let b = Bubble.frame(layout: layout, head: head), bottom = b.origin.y + b.size.y
    #expect(v.contains { $0.colorA == outline && $0.position.y > bottom + 10 * u })      // the tail's sides are outlined too
    // The box's edge stays open over the tail's root: no outline triangle covers its bottom side between the tail's sides.
    var covered = false
    var x = b.tail[0].x + 3 * u
    while x <= b.tail[2].x - 3 * u {
        stride(from: 0, to: v.count - 2, by: 3).forEach { i in
            if v[i].colorA == outline, triangle(v[i].position, v[i + 1].position, v[i + 2].position, contains: SIMD2(x, bottom)) {
                covered = true
            }
        }
        x += u
    }
    #expect(!covered)
}
/// Whether `p` lies inside the triangle a, b, c or on its edge.
private func triangle(_ a: SIMD2<Float>, _ b: SIMD2<Float>, _ c: SIMD2<Float>, contains p: SIMD2<Float>) -> Bool {
    func side(_ o: SIMD2<Float>, _ q: SIMD2<Float>) -> Float { (q.x - o.x) * (p.y - o.y) - (q.y - o.y) * (p.x - o.x) }
    let d1 = side(a, b), d2 = side(b, c), d3 = side(c, a)
    return !((d1 < 0 || d2 < 0 || d3 < 0) && (d1 > 0 || d2 > 0 || d3 > 0))
}
@Test func theBubbleTextIsCentredInIt() {
    let head = Snowman.body(layout: layout, drift: Drift(width: 1512, seed: 1)).head
    let b = Bubble.frame(layout: layout, head: head)
    let label = Bubble.label(layout: layout, head: head, lines: ["a", "b", "c"], opacity: 0.5)
    #expect(simd_distance(label.center, b.origin + b.size / 2) < 0.01 && label.angle == 0 && label.opacity == 0.5)
    #expect(label.content.lines.map(\.text) == ["a", "b", "c"])
    #expect(zip(label.content.lines.map(\.centerY), [15, 30, 45]).allSatisfy { abs($0 - Float($1) * u) < 0.01 })
    #expect(label.content.lines.allSatisfy { abs($0.style.size - 11.5 * u) < 0.001 && $0.style.color == SIMD4<Float>.rgb(0x1C2430) })
}
