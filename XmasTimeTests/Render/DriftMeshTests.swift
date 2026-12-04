import Testing
@testable import XmasTime

@Test func meshIsEmptyWithoutSnow() {
    let flat = DriftShape(heights: [0, 0, 0], columnWidth: 8, groundY: 48)
    #expect(DriftMesh.vertices(for: flat, viewportHeight: 64, shadowStrength: 0.25).isEmpty)
    #expect(DriftMesh.vertices(for: DriftShape(heights: [5], columnWidth: 8, groundY: 48), viewportHeight: 64, shadowStrength: 0.25).isEmpty)
}
@Test func meshCoversEveryColumnGap() {
    let shape = DriftShape(heights: [10, 20, 10], columnWidth: 8, groundY: 48)
    let v = DriftMesh.vertices(for: shape, viewportHeight: 64, shadowStrength: 0.25)
    #expect(v.count == 36)
    #expect(v.map(\.position.y).min() == 48 - 20 - DriftMesh.fade)
    #expect(v.map(\.position.y).max() == 64)
    #expect(v.map(\.position.x).min() == 0 && v.map(\.position.x).max() == 16)
    #expect(MemoryLayout<DriftVertex>.stride == 32)
}
@Test func appendingAddsWhatVerticesReturns() {
    let shape = DriftShape(heights: [0, 4, 6, 5, 0], columnWidth: 8, groundY: 945)
    var buffer = [DriftVertex(position: .zero, color: .zero)]
    DriftMesh.append(shape, viewportHeight: 945, shadowStrength: 0.5, into: &buffer)
    #expect(Array(buffer.dropFirst()) == DriftMesh.vertices(for: shape, viewportHeight: 945, shadowStrength: 0.5))
    var empty: [DriftVertex] = []
    DriftMesh.append(DriftShape(heights: [0, 0], columnWidth: 8, groundY: 945), viewportHeight: 945, shadowStrength: 0.5, into: &empty)
    #expect(empty.isEmpty)
}
