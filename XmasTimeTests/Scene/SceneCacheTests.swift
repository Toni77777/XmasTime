import simd
import Testing
@testable import XmasTime

private let layout = SceneLayout(size: SIMD2(1512, 945))
private let meshes = ThemeMeshes(theme: .classic, unit: layout.unit)
private func built(_ cache: inout SceneCache, drift: Drift, cap: Float,
                   layout: SceneLayout = layout) -> (vertices: [ShapeVertex], base: SIMD2<Float>?) {
    var vertices: [ShapeVertex] = []
    let base = cache.appendStatic(layout: layout, drift: drift, capAmount: cap, meshes: ThemeMeshes(theme: .classic, unit: layout.unit), into: &vertices)
    return (vertices, base)
}

@Test func staticGeometryIsBuiltOnceWhileNothingChanges() {
    var cache = SceneCache()
    let drift = Drift(width: 1512, seed: 1)
    let first = built(&cache, drift: drift, cap: 0.5), second = built(&cache, drift: drift, cap: 0.5)
    #expect(cache.rebuilds == 1 && !first.vertices.isEmpty && first.vertices == second.vertices && first.base == second.base)
    var fresh: [ShapeVertex] = []
    Sign.append(layout: layout, drift: drift, capAmount: 0.5, meshes: meshes, into: &fresh)
    Tree.appendBody(layout: layout, base: Tree.base(layout: layout, drift: drift), capAmount: 0.5, meshes: meshes, into: &fresh)
    #expect(first.vertices == fresh && first.base == Tree.base(layout: layout, drift: drift))    // the sign, then the tree's body
    var seeded = [first.vertices[0]]
    _ = cache.appendStatic(layout: layout, drift: drift, capAmount: 0.5, meshes: meshes, into: &seeded)
    #expect(seeded == [first.vertices[0]] + first.vertices && cache.rebuilds == 1)                // appended after what is there
}
@Test func smallChangesReuseTheGeometryAndLargerOnesRebuildIt() {
    var cache = SceneCache()
    let drift = Drift(width: 1512, seed: 1)
    let first = built(&cache, drift: drift, cap: 0.5)
    #expect(built(&cache, drift: drift, cap: 0.5 + SceneCache.capStep * 0.9).vertices == first.vertices && cache.rebuilds == 1)
    #expect(built(&cache, drift: drift, cap: 0.5 + SceneCache.capStep * 1.1).vertices != first.vertices && cache.rebuilds == 2)
    var snowy = drift
    (0..<200).forEach { _ in snowy.deposit(at: layout.treeX); snowy.deposit(at: layout.signX) }       // the ground rises by much more than a quarter point
    let raised = built(&cache, drift: snowy, cap: 0.5 + SceneCache.capStep * 1.1)
    #expect(cache.rebuilds == 3 && raised.base!.y < first.base!.y - SceneCache.groundStep)
    _ = built(&cache, drift: snowy, cap: 0.5 + SceneCache.capStep * 1.1, layout: SceneLayout(size: SIMD2(1400, 945)))
    #expect(cache.rebuilds == 4)                                                                  // another size
}
@Test func noRoomForTheCharactersMeansNothingIsBuilt() {
    var cache = SceneCache()
    let narrow = built(&cache, drift: Drift(width: 400, seed: 1), cap: 0.5, layout: SceneLayout(size: SIMD2(400, 945)))
    #expect(narrow.vertices.isEmpty && narrow.base == nil && cache.rebuilds == 0)
}

@Test func ornamentsAndGiftsAreCachedWithTheTree() {
    var cache = SceneCache(); let drift = Drift(width: 1512, seed: 1)
    var plain: [ShapeVertex] = [], dressed: [ShapeVertex] = [], again: [ShapeVertex] = [], extra: [ShapeVertex] = []
    _ = cache.appendStatic(layout: layout, drift: drift, capAmount: 0, meshes: meshes, into: &plain)
    let base = cache.appendStatic(layout: layout, drift: drift, capAmount: 0, ornaments: 5, gifts: 2, meshes: meshes, into: &dressed)
    #expect(cache.rebuilds == 2 && dressed.count > plain.count && Array(dressed.prefix(plain.count)) == plain)
    Ornaments.append(base: base!, unit: layout.unit, range: 0..<5, meshes: meshes, into: &extra)
    Gifts.append(layout: layout, drift: drift, count: 2, capAmount: 0, meshes: meshes, into: &extra)
    #expect(Array(dressed.suffix(extra.count)) == extra)
    _ = cache.appendStatic(layout: layout, drift: drift, capAmount: 0, ornaments: 5, gifts: 2, meshes: meshes, into: &again)
    #expect(cache.rebuilds == 2 && again == dressed)
}
@Test func theCacheWatchesTheGroundUnderTheGifts() {
    var cache = SceneCache(); var drift = Drift(width: 1512, seed: 1)
    var out: [ShapeVertex] = []
    _ = cache.appendStatic(layout: layout, drift: drift, capAmount: 0, gifts: 3, meshes: meshes, into: &out)
    (0..<40).forEach { _ in drift.deposit(at: Gifts.middleX(1, layout: layout, meshes: meshes)) }
    #expect(abs(layout.ground(at: layout.treeX, drift: drift) - layout.ground(at: layout.treeX, drift: Drift(width: 1512, seed: 1))) < SceneCache.groundStep)
    out = []; _ = cache.appendStatic(layout: layout, drift: drift, capAmount: 0, gifts: 3, meshes: meshes, into: &out)
    #expect(cache.rebuilds == 2)
}
