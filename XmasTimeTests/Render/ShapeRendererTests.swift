import Metal
import Testing
@testable import XmasTime

private func box(_ x0: Float, _ y0: Float, _ x1: Float, _ y1: Float) -> [SIMD2<Float>] { [SIMD2(x0, y0), SIMD2(x1, y0), SIMD2(x1, y1), SIMD2(x0, y1)] }
private func shapes(back: [ShapeVertex] = [], scene: [ShapeVertex] = [], glow: [ShapeVertex] = [], additive: Bool = true,
                    flakes: [FlakeInstance] = [], nearStart: Int = 0) -> SnowFrame {
    SnowFrame(viewportPoints: SIMD2(64, 64), shadowStrength: 0, flakes: flakes, drift: nil, nearFlakeStart: nearStart,
              backShapes: back, sceneShapes: scene, glowShapes: glow, glowIsAdditive: additive)
}
private let red = Paint.solid(.rgb(0xFF0000)), blue = Paint.solid(.rgb(0x0000FF))

@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func solidShapeFillsItsPolygon() throws {
    let px = try render(renderer(), frame: shapes(scene: ShapeMesh.fill(box(16, 16, 48, 48), paint: red)), side: 64)
    #expect(px[32][32] == BGRA(b: 0, g: 0, r: 255, a: 255) && px[4][4].a == 0)
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func softEdgeFadesOverOnePoint() throws {
    let px = try render(renderer(), frame: shapes(scene: ShapeMesh.fill(box(16, 16, 48, 48), paint: red)), side: 64)
    #expect(px[32][15].a > 60 && px[32][15].a < 200)       // half a point outside the edge
    #expect(px[32][13].a == 0 && px[32][16].a == 255)
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func linearGradientRunsFromStartToEnd() throws {
    let paint = Paint.linear(from: SIMD2(0, 0), to: SIMD2(0, 64), start: .rgb(0x000000), end: .rgb(0xFFFFFF))
    let px = try render(renderer(), frame: shapes(scene: ShapeMesh.fill(box(0, 0, 64, 64), paint: paint)), side: 64)
    #expect(px[2][32].r < 20 && px[61][32].r > 235 && px[32][32].r > 115 && px[32][32].r < 140)
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func radialGradientIsBrightestAtItsCentre() throws {
    let paint = Paint.radial(center: SIMD2(32, 32), radius: 20, inner: .rgb(0xFFFFFF), outer: .rgb(0x0000FF))
    let disc = ShapeMesh.fill(ShapeMesh.ellipse(center: SIMD2(32, 32), radii: SIMD2(20, 20)), paint: paint)
    let px = try render(renderer(), frame: shapes(scene: disc), side: 64)
    #expect(px[32][32].r > 240 && px[32][50].r < 40 && px[32][50].b > 230)
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func translucentShapesArePremultiplied() throws {
    let half = ShapeMesh.fill(box(16, 16, 48, 48), paint: .solid(SIMD4(1, 0, 0, 0.5)))
    let p = try render(renderer(), frame: shapes(scene: half), side: 64)[32][32]
    #expect(abs(Int(p.r) - 128) <= 2 && abs(Int(p.a) - 128) <= 2 && p.g == 0)
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func layersAreDrawnInOrder() throws {
    let a = ShapeMesh.fill(box(16, 16, 48, 48), paint: red), b = ShapeMesh.fill(box(16, 16, 48, 48), paint: blue)
    let flake = [FlakeInstance(center: SIMD2(32, 32), radius: 6, alpha: 1)]
    #expect(try render(renderer(), frame: shapes(scene: a + b), side: 64)[32][32].b == 255)                    // later covers earlier
    #expect(try render(renderer(), frame: shapes(back: b, scene: a), side: 64)[32][32].r == 255)               // scene over back
    #expect(try render(renderer(), frame: shapes(scene: b, flakes: flake, nearStart: 0), side: 64)[32][32].r == 255)   // near flake over the scene
    #expect(try render(renderer(), frame: shapes(scene: b, flakes: flake, nearStart: 1), side: 64)[32][32].r == 0)     // far flake behind it
    var withDrift = shapes(back: a, scene: [])
    withDrift.drift = DriftShape(heights: Array(repeating: 40, count: 9), columnWidth: 8, groundY: 64)
    #expect(try render(renderer(), frame: withDrift, side: 64)[40][32].g > 200)                                // the drift covers the back layer
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func additiveGlowAddsUp() throws {
    let faint = Paint.solid(SIMD4(1, 1, 1, 0.3))
    let two = ShapeMesh.fill(box(16, 16, 48, 48), paint: faint) + ShapeMesh.fill(box(16, 16, 48, 48), paint: faint)
    #expect(abs(Int(try render(renderer(), frame: shapes(glow: two, additive: true), side: 64)[32][32].r) - 153) <= 3)
    #expect(abs(Int(try render(renderer(), frame: shapes(glow: two, additive: false), side: 64)[32][32].r) - 130) <= 3)
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func glowIsVisibleOnWhiteWhenNotAdditive() throws {
    let white = MTLClearColor(red: 1, green: 1, blue: 1, alpha: 1)
    let halo = ShapeMesh.fill(box(16, 16, 48, 48), paint: .solid(SIMD4(1, 0.3, 0.3, 0.5)))
    #expect(try render(renderer(), frame: shapes(glow: halo, additive: false), side: 64, clear: white)[32][32].g < 200)   // tinted
    #expect(try render(renderer(), frame: shapes(glow: halo, additive: true), side: 64, clear: white)[32][32].g == 255)    // adding to white changes nothing
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func backToBackShapeFramesKeepTheirOwnShapes() throws {
    let r = try renderer(), queue = try #require(r.device.makeCommandQueue())
    let first = try commitFrame(r, queue: queue, frame: shapes(scene: ShapeMesh.fill(box(4, 4, 28, 60), paint: red)), side: 64)
    let second = try commitFrame(r, queue: queue, frame: shapes(scene: ShapeMesh.fill(box(36, 4, 60, 60), paint: red)), side: 64)
    let a = first.pixels(), b = second.pixels()
    #expect(a[32][16].a == 255 && a[32][48].a == 0 && b[32][48].a == 255 && b[32][16].a == 0)
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func renderersCanShareTheirPipelines() throws {
    let pipelines = try #require(RenderPipelines(device: MTLCreateSystemDefaultDevice()))
    let one = SnowRenderer(pipelines: pipelines), two = SnowRenderer(pipelines: pipelines)
    #expect(one.pipelines === two.pipelines && one.device === pipelines.device)
    let frame = shapes(scene: ShapeMesh.fill(box(16, 16, 48, 48), paint: red))
    #expect(try render(one, frame: frame, side: 64)[32][32].r == 255 && render(two, frame: frame, side: 64)[32][32].r == 255)
    #expect(RenderPipelines(device: nil) == nil)
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func eachLayerIsReadFromItsOwnPartOfTheBuffer() throws {
    let left = ShapeMesh.fill(box(4, 4, 20, 60), paint: red), right = ShapeMesh.fill(box(44, 4, 60, 60), paint: blue)
    let px = try render(renderer(), frame: shapes(back: left, scene: [], glow: right, additive: false), side: 64)   // an empty layer between two full ones
    #expect(px[32][12] == BGRA(b: 0, g: 0, r: 255, a: 255) && px[32][52] == BGRA(b: 255, g: 0, r: 0, a: 255) && px[32][32].a == 0)
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func nearFlakesAreDrawnFromTheirOwnPartOfTheBuffer() throws {
    let flakes = [FlakeInstance(center: SIMD2(16, 32), radius: 6, alpha: 1), FlakeInstance(center: SIMD2(48, 32), radius: 6, alpha: 1)]
    let px = try render(renderer(), frame: shapes(scene: ShapeMesh.fill(box(0, 0, 64, 64), paint: blue), flakes: flakes, nearStart: 1), side: 64)
    #expect(px[32][16] == BGRA(b: 255, g: 0, r: 0, a: 255))                                 // the far flake is behind the shape
    #expect(px[32][48] == BGRA(b: 255, g: 255, r: 255, a: 255))                             // the near flake is in front
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func sceneOpacityScalesOnlyTheSceneShapes() throws {
    let frame = SnowFrame(viewportPoints: SIMD2(64, 64), shadowStrength: 0, flakes: [], drift: nil,
                          backShapes: ShapeMesh.fill(box(0, 0, 16, 16), paint: blue), sceneShapes: ShapeMesh.fill(box(32, 32, 60, 60), paint: red),
                          sceneOpacity: 0.5)
    let px = try render(renderer(), frame: frame, side: 64)
    #expect(abs(Int(px[46][46].a) - 128) <= 3 && abs(Int(px[46][46].r) - 128) <= 3 && px[8][8].a == 255)
}
