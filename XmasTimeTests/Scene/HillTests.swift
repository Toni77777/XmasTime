import simd
import Testing
@testable import XmasTime

private let layout = SceneLayout(size: SIMD2(1512, 945))
private let u: Float = 945.0 / 690

@Test func theHillTopsOutAboveTheDock() {
    #expect(abs(Hill.top(layout: layout, dockHeight: 70) - (70 + 87 * u)) < 0.001)
    #expect(abs(Hill.top(layout: layout, dockHeight: 0) - 87 * u) < 0.001)                    // no Dock at the bottom: the hill alone
    #expect(Hill.top(layout: layout, dockHeight: -5) == Hill.top(layout: layout, dockHeight: 0))
    #expect(Hill.top(layout: SceneLayout(size: SIMD2(1512, 0)), dockHeight: 70) == 0)
}
@Test func theHillIsFlatUnderTheCharactersAndSlopesAway() {
    let top = Hill.top(layout: layout, dockHeight: 70)
    func h(_ x: Float) -> Float { Hill.height(at: x, layout: layout, top: top) }
    [layout.signX - 70 * u, layout.signX, layout.treeX, layout.snowmanX, layout.snowmanX + 40 * u].forEach { x in #expect(h(x) == top) }
    #expect(h(layout.signX - 405 * u) == 0 && h(0) == 0)
    let slope = stride(from: layout.signX - 405 * u, through: layout.signX - 75 * u, by: 8).map(h)
    #expect(zip(slope, slope.dropFirst()).allSatisfy { $0 <= $1 && $1 - $0 < 6 })              // rises steadily, never a step
    #expect(h(1512) > 0.8 * top && h(1512) < top)                                             // still high at the right edge
    #expect(h(.nan) == 0 && Hill.height(at: layout.treeX, layout: layout, top: 0) == 0)
}
