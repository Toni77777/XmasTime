import Metal
import simd
import Testing
@testable import XmasTime

private let red = SIMD4<Float>(1, 0, 0, 1)
private func label(_ text: String, center: SIMD2<Float> = SIMD2(32, 32)) -> TextLabel {
    TextLabel(content: TextContent(size: SIMD2(40, 20), lines: [TextLine(text: text, style: TextStyle(size: 18, weight: 0.56, color: red), centerY: 10)], shadow: nil),
              center: center, angle: 0, opacity: 1)
}
private func square(_ c: SIMD4<Float>, _ x0: Float = 0, _ y0: Float = 0, _ x1: Float = 64, _ y1: Float = 64) -> [ShapeVertex] {
    ShapeMesh.fill([SIMD2(x0, y0), SIMD2(x1, y0), SIMD2(x1, y1), SIMD2(x0, y1)], paint: .solid(c))
}
private func frame(scene: [ShapeVertex] = [], labels: [TextLabel] = [], events: [ShapeVertex] = [], glow: [ShapeVertex] = [],
                   flakes: [FlakeInstance] = [], nearStart: Int = 0) -> SnowFrame {
    SnowFrame(viewportPoints: SIMD2(64, 64), shadowStrength: 0, flakes: flakes, drift: nil, nearFlakeStart: nearStart,
              sceneShapes: scene, glowShapes: glow, glowIsAdditive: false, eventShapes: events, labels: labels, textScale: 1)
}
private func redPixels(_ px: [[BGRA]]) -> Int { px.joined().filter { $0.r > 180 && $0.g < 60 && $0.b < 60 }.count }

@Test func textVertexIsTwentyFourBytes() {
    #expect(MemoryLayout<TextVertex>.stride == 24)
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func labelsAreDrawnOverTheScene() throws {
    let px = try render(renderer(), frame: frame(scene: square(SIMD4(0, 0, 1, 1)), labels: [label("MM")]), side: 64)
    #expect(redPixels(px) > 20 && px[2][2] == BGRA(b: 255, g: 0, r: 0, a: 255))
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func nearFlakesCoverLabelsAndFarFlakesDoNot() throws {
    let flake = [FlakeInstance(center: SIMD2(32, 32), radius: 30, alpha: 1)]
    #expect(redPixels(try render(renderer(), frame: frame(labels: [label("MM")], flakes: flake, nearStart: 0), side: 64)) == 0)
    #expect(redPixels(try render(renderer(), frame: frame(labels: [label("MM")], flakes: flake, nearStart: 1), side: 64)) > 20)
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func eventsSitBetweenNearFlakesAndTheGlow() throws {
    let flake = [FlakeInstance(center: SIMD2(32, 32), radius: 30, alpha: 1)], green = SIMD4<Float>(0, 1, 0, 1)
    #expect(try render(renderer(), frame: frame(events: square(green, 16, 16, 48, 48), flakes: flake), side: 64)[32][32] == BGRA(b: 0, g: 255, r: 0, a: 255))
    #expect(try render(renderer(), frame: frame(events: square(green, 16, 16, 48, 48), glow: square(red, 16, 16, 48, 48), flakes: flake), side: 64)[32][32] == BGRA(b: 0, g: 0, r: 255, a: 255))
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func labelTexturesAreMadeOnlyWhenTheTextChanges() throws {
    let r = try renderer()
    _ = try render(r, frame: frame(labels: [label("A")]), side: 64); #expect(r.textTextureBuilds == 1)
    var moved = label("A", center: SIMD2(30, 40)); moved.angle = 0.3
    _ = try render(r, frame: frame(labels: [moved]), side: 64); #expect(r.textTextureBuilds == 1)
    _ = try render(r, frame: frame(labels: [label("B")]), side: 64); #expect(r.textTextureBuilds == 2)
    _ = try render(r, frame: frame(labels: [label("A"), label("B")]), side: 64); #expect(r.textTextureBuilds == 3)
    _ = try render(r, frame: frame(labels: [label("A"), label("B")]), side: 64); #expect(r.textTextureBuilds == 3)
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func aFrameWithoutLabelsDrawsAsBefore() throws {
    let plain = SnowFrame(viewportPoints: SIMD2(64, 64), shadowStrength: 0, flakes: [], drift: nil, sceneShapes: square(red, 16, 16, 48, 48))
    #expect(try render(renderer(), frame: plain, side: 64)[32][32] == BGRA(b: 0, g: 0, r: 255, a: 255))
}
