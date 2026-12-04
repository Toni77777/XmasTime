import CoreGraphics
import simd
import Testing
@testable import XmasTime

private let layout = SceneLayout(size: SIMD2(1512, 864))
private let u: Float = 864.0 / 690
private let drift = Drift(width: 1512, seed: 1)
private let meshes = ThemeMeshes(theme: .classic, unit: layout.unit)
private func bounds(_ v: [ShapeVertex]) -> (min: SIMD2<Float>, max: SIMD2<Float>) {
    (v.map(\.position).reduce(SIMD2(Float.infinity, .infinity)) { simd_min($0, $1) }, v.map(\.position).reduce(SIMD2(-Float.infinity, -.infinity)) { simd_max($0, $1) })
}

@Test func theTreeStandsOnTheGround() {
    let base = Tree.base(layout: layout, drift: drift)
    #expect(abs(base.x - layout.treeX) < 0.001 && abs(base.y - (864 + 7 * u)) < 0.001)
    #expect(Tree.starCenter(base: base, unit: u) == SIMD2(base.x, base.y - 186 * u))
}
@Test func tiersGetNarrowerTowardTheTop() {
    let base = Tree.base(layout: layout, drift: drift)
    let placed = CGAffineTransform(a: CGFloat(u), b: 0, c: 0, d: CGFloat(u), tx: CGFloat(base.x), ty: CGFloat(base.y))
    let boxes = (0..<4).map { ClassicTheme.tierPath($0).boundingBoxOfPath.applying(placed) }   // drawn in units about the base
    boxes.enumerated().forEach { i, box in
        let t = ClassicTheme.tiers[i]
        #expect(abs(Float(box.midX) - base.x) < 0.5 && abs(Float(box.width) - 2 * t.halfWidth * u) < 1.5)
        #expect(abs(Float(box.minY) - (base.y - (t.bottom + t.height) * u)) < 0.5)
        #expect(Float(box.maxY) > base.y - t.bottom * u && Float(box.maxY) < base.y - t.bottom * u + 8.1 * u)
    }
    #expect(boxes[0].width > boxes[1].width && boxes[2].width > boxes[3].width && boxes[3].minY < boxes[2].minY)
}
@Test func lightStringsCarryTwelveBulbs() {
    let base = Tree.base(layout: layout, drift: drift), bulbs = Tree.stringBulbs(base: base, meshes: meshes)
    #expect(bulbs.count == 12 && bulbs.map(\.index) == Array(100..<112) && bulbs.allSatisfy { !$0.pointsUp })
    #expect(bulbs.allSatisfy { abs($0.center.x - base.x) < 0.6 * 76 * u + 1 && $0.center.y < base.y - 22 * u && $0.center.y > base.y - 150 * u })
}
@Test func theWholeTreeFitsItsBox() {
    let base = Tree.base(layout: layout, drift: drift)
    let tree = Tree.shapes(layout: layout, drift: drift, time: 1, lights: LightSettings(), capAmount: 0, meshes: meshes)
    let b = bounds(tree.body)
    #expect(b.min.x > base.x - 80 * u && b.max.x < base.x + 80 * u && b.min.y > base.y - 202 * u && b.max.y < base.y + 2)
    #expect(tree.body[0].colorA == SIMD4<Float>.rgb(0x6B4423))                              // the trunk is drawn first
    #expect(tree.body.contains { $0.colorA == SIMD4<Float>.rgb(0xFFD24D) })                 // the star
    #expect(tree.glow.count == 12 * 3 * 16 + 3 * 24)                                                // twelve bulbs and the star's halo
}
@Test func snowSettlesOnTheTree() {
    let bare = Tree.shapes(layout: layout, drift: drift, time: 1, lights: LightSettings(), capAmount: 0, meshes: meshes)
    let snowy = Tree.shapes(layout: layout, drift: drift, time: 1, lights: LightSettings(), capAmount: 1, meshes: meshes)
    #expect(snowy.body.count > bare.body.count)
    #expect(bare.body.contains { $0.colorA == SIMD4<Float>.rgb(0xFFFFFF) && $0.kind == 0 && $0.position.y < Tree.base(layout: layout, drift: drift).y - 100 * u } == false)
    let white = snowy.body.filter { $0.colorA == SIMD4<Float>.rgb(0xFFFFFF) && $0.kind == 0 }
    #expect(!white.isEmpty && bounds(white).min.x > Tree.base(layout: layout, drift: drift).x - 80 * u)
}
@Test func theTreeRisesWithTheDrift() {
    var deep = Drift(width: 1512, seed: 1)
    (0..<120).forEach { _ in deep.deposit(at: layout.treeX) }
    #expect(Tree.base(layout: layout, drift: deep).y < Tree.base(layout: layout, drift: drift).y - 10)
}
@Test func appendingATreeKeepsWhatIsThere() {
    let whole = Tree.shapes(layout: layout, drift: drift, time: 2, lights: LightSettings(), capAmount: 0.5, meshes: meshes)
    var body = Array(whole.body.prefix(3)), glow = Array(whole.glow.prefix(3))
    Tree.append(layout: layout, drift: drift, time: 2, lights: LightSettings(), capAmount: 0.5, meshes: meshes, body: &body, glow: &glow)
    #expect(body == Array(whole.body.prefix(3)) + whole.body && glow == Array(whole.glow.prefix(3)) + whole.glow)
}
@Test func theBodyAndTheLightsMakeTheWholeTree() {
    let base = Tree.base(layout: layout, drift: drift), lights = LightSettings()
    let whole = Tree.shapes(layout: layout, drift: drift, time: 2, lights: lights, capAmount: 0.5, meshes: meshes)
    var body: [ShapeVertex] = [], glow: [ShapeVertex] = []
    Tree.appendBody(layout: layout, base: base, capAmount: 0.5, meshes: meshes, into: &body)
    let bodyCount = body.count
    Tree.appendLights(layout: layout, base: base, time: 2, lights: lights, meshes: meshes, body: &body, glow: &glow)
    #expect(body == whole.body && glow == whole.glow && bodyCount > 0 && bodyCount < body.count)
    let later = Tree.shapes(layout: layout, drift: drift, time: 7.5, lights: lights, capAmount: 0.5, meshes: meshes)
    #expect(Array(later.body.prefix(bodyCount)) == Array(whole.body.prefix(bodyCount)))      // the body does not depend on time
    #expect(later.body != whole.body)                                                        // the bulbs do
}
@Test func stringBulbsHangClearOfTheTierAbove() {
    let base = Tree.base(layout: layout, drift: drift)
    let bulbs = Tree.stringBulbs(base: base, meshes: meshes)                                 // 5 on the lowest string, then 4, then 3
    [(0, 0..<5), (1, 5..<9), (2, 9..<12)].forEach { tier, range in
        let lowestOfTierAbove = base.y - ClassicTheme.tiers[tier + 1].bottom * u + 8 * u    // its scallops reach 8 u below its bottom line
        #expect(bulbs[range].allSatisfy { $0.center.y - 2 * u > lowestOfTierAbove })        // so drawing the bulbs after every tier changes nothing
    }
}

@Test func theHaloGrowsOnTheLastDays() {
    let base = Tree.base(layout: layout, drift: Drift(width: 1512, seed: 1)), star = Tree.starCenter(base: base, unit: u)
    var normal: [ShapeVertex] = [], bright: [ShapeVertex] = [], body: [ShapeVertex] = []
    Tree.appendLights(layout: layout, base: base, time: 0, lights: LightSettings(), meshes: meshes, body: &body, glow: &normal)
    Tree.appendLights(layout: layout, base: base, time: 0, lights: LightSettings(), haloScale: 1.5, meshes: meshes, body: &body, glow: &bright)
    func reach(_ v: [ShapeVertex]) -> Float { v.suffix(3 * 24).map { simd_distance($0.position, star) }.max()! }
    #expect(abs(reach(normal) - 30 * u) < 0.01 && abs(reach(bright) - 45 * u) < 0.01)
}
