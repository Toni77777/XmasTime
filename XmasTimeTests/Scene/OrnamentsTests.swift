import simd
import Testing
@testable import XmasTime

private let layout = SceneLayout(size: SIMD2(1512, 945))
private let u: Float = 945.0 / 690
private let base = SIMD2<Float>(1512 - 215 * 945.0 / 690, 945)
private let meshes = ThemeMeshes(theme: .classic, unit: u)
private let classicColors: [UInt32] = [0xE63946, 0xF4C430, 0x3FA7F5, 0xF08CD8, 0xF2F4F8, 0xFF9F43]

@Test func twentyFourOrnamentsHangOnTheTiers() {
    let places = Ornaments.places(tiers: ClassicTheme.tiers, colors: classicColors)           // in units, the tree's base at the origin
    #expect(places.count == 24 && Ornaments.places(tiers: ClassicTheme.tiers, colors: classicColors) == places && ClassicTheme.tree.ornaments == places)
    #expect([0, 1, 2, 3].map { t in places.filter { $0.tier == t }.count } == [9, 7, 5, 3])
    places.forEach { p in
        let tier = ClassicTheme.tiers[p.tier], yB = -tier.bottom
        #expect(abs(p.radius - (4.9 - 0.45 * Float(p.tier))) < 0.001)
        #expect(abs(p.center.x) <= 0.8 * 0.93 * tier.halfWidth)
        #expect(p.center.y <= yB - 0.069 * tier.height && p.center.y >= yB - 0.531 * tier.height)
        #expect(classicColors.contains(p.color))
    }
}
@Test func ornamentsAppearInOrderAndTheNewestPops() {
    var one: [ShapeVertex] = [], all: [ShapeVertex] = [], none: [ShapeVertex] = [], clamped: [ShapeVertex] = [], tail: [ShapeVertex] = []
    Ornaments.append(base: base, unit: u, range: 0..<1, meshes: meshes, into: &one)
    Ornaments.append(base: base, unit: u, range: 0..<24, meshes: meshes, into: &all)
    Ornaments.append(base: base, unit: u, range: 0..<0, meshes: meshes, into: &none)
    Ornaments.append(base: base, unit: u, range: 20..<30, meshes: meshes, into: &clamped)
    Ornaments.append(base: base, unit: u, range: 20..<24, meshes: meshes, into: &tail)
    #expect(!one.isEmpty && all.count == 24 * one.count && Array(all.prefix(one.count)) == one && none.isEmpty && clamped == tail)
    #expect(Ornaments.popScale(age: 0) == 1 && abs(Ornaments.popScale(age: 0.3) - 1.9) < 0.001)
    #expect(Ornaments.popScale(age: 0.6) == 1 && Ornaments.popScale(age: -1) == 1)
    var popped: [ShapeVertex] = [], still: [ShapeVertex] = []
    Ornaments.appendOne(5, base: base, unit: u, scale: 1.9, meshes: meshes, into: &popped)
    Ornaments.appendOne(5, base: base, unit: u, scale: 1, meshes: meshes, into: &still)
    func width(_ v: [ShapeVertex]) -> Float { v.map(\.position.x).max()! - v.map(\.position.x).min()! }
    #expect(width(popped) > 1.5 * width(still))
}
@Test func giftsStandUnderTheTree() {
    let drift = Drift(width: 1512, seed: 1)
    var three: [ShapeVertex] = [], two: [ShapeVertex] = [], none: [ShapeVertex] = [], many: [ShapeVertex] = []
    Gifts.append(layout: layout, drift: drift, count: 3, capAmount: 0, meshes: meshes, into: &three)
    Gifts.append(layout: layout, drift: drift, count: 2, capAmount: 0, meshes: meshes, into: &two)
    Gifts.append(layout: layout, drift: drift, count: 0, capAmount: 0, meshes: meshes, into: &none)
    Gifts.append(layout: layout, drift: drift, count: 9, capAmount: 0, meshes: meshes, into: &many)
    #expect(none.isEmpty && !two.isEmpty && three.count > two.count && Array(three.prefix(two.count)) == two && many == three)
    let xs = three.map(\.position.x), ys = three.map(\.position.y)
    #expect(xs.min()! > layout.treeX - 51 * u && xs.max()! < layout.treeX + 56 * u)
    #expect(ys.max()! <= 945 + 3 * u + 1.01)                 // the boxes stand 3 units into the snow
    #expect(three.contains { $0.colorA == SIMD4<Float>.rgb(0x2A9D8F) })
}
@Test func snowSettlesOnGifts() {
    let drift = Drift(width: 1512, seed: 1)
    var bare: [ShapeVertex] = [], snowy: [ShapeVertex] = []
    Gifts.append(layout: layout, drift: drift, count: 3, capAmount: 0, meshes: meshes, into: &bare)
    Gifts.append(layout: layout, drift: drift, count: 3, capAmount: 1, meshes: meshes, into: &snowy)
    let outline = ShapeVertex(position: .zero, coverage: 1, paint: .solid(meshes.colors.snowOutline)).colorA
    #expect(snowy.count > bare.count && snowy.contains { $0.colorA == outline } && !bare.contains { $0.colorA == outline })
}
