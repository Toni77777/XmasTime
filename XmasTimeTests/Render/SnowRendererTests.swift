import Metal
import Testing
@testable import XmasTime

private func dot(_ x: Float, _ y: Float, r: Float = 10, a: Float = 1) -> FlakeInstance {
    FlakeInstance(center: SIMD2(x, y), radius: r, alpha: a)
}

private func frame(_ flakes: [FlakeInstance], side: Float, shadow: Float = 0) -> SnowFrame {
    SnowFrame(viewportPoints: SIMD2(side, side), shadowStrength: shadow, flakes: flakes, drift: nil)
}

@Test func instanceCopiesFlake() {
    let flake = Snowflake(position: SIMD2(10, 20), depth: 1, radius: 5.1, fallSpeed: 82, phase: 0, rotation: 0.7, spin: 0, impulse: .zero)
    #expect(FlakeInstance(flake) == FlakeInstance(center: SIMD2(10, 20), radius: 5.1, alpha: 1.0, rotation: 0.7, crystal: 1))
    #expect(MemoryLayout<FlakeInstance>.stride == 24)
}

@Test func nilDeviceGivesNilRenderer() { #expect(SnowRenderer(device: nil) == nil) }

@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil))
func drawsOpaqueDiscOnTransparentBackground() throws {
    // Render one flake of radius 10 and alpha 1 at the centre of a 64 x 64 texture
    // (viewportPoints 64 x 64, clear colour 0,0,0,0), then read the texture back.
    let pixels = try render(renderer(), frame: frame([dot(32, 32)], side: 64), side: 64)
    #expect(pixels[32][32] == BGRA(b: 255, g: 255, r: 255, a: 255))   // inside the disc
    #expect(pixels[2][2] == BGRA(b: 0, g: 0, r: 0, a: 0))             // outside: fully transparent
    #expect(pixels[32][2] == BGRA(b: 0, g: 0, r: 0, a: 0))
}

@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil))
func emptyFlakeListDrawsNothing() throws {
    let pixels = try render(renderer(), frame: frame([], side: 16), side: 16)
    #expect(pixels.allSatisfy { $0.allSatisfy { $0 == BGRA(b: 0, g: 0, r: 0, a: 0) } })
}

@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil))
func backToBackFramesKeepTheirOwnFlakes() throws {
    let r = try renderer()
    let queue = try makeQueue(r)
    // Commit frame B before frame A has finished, as frames in flight do.
    let frameA = try commitFrame(r, queue: queue, frame: frame([dot(16, 32, r: 6)], side: 64), side: 64)
    let frameB = try commitFrame(r, queue: queue, frame: frame([dot(48, 32, r: 6)], side: 64), side: 64)
    let white = BGRA(b: 255, g: 255, r: 255, a: 255), clear = BGRA(b: 0, g: 0, r: 0, a: 0)
    let a = frameA.pixels(), b = frameB.pixels()
    #expect(a[32][16] == white)
    #expect(a[32][48] == clear)
    #expect(b[32][16] == clear)
    #expect(b[32][48] == white)
}

@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func yAxisPointsDown() throws {
    let px = try render(renderer(), frame: frame([dot(16, 8, r: 5)], side: 64), side: 64)
    #expect(px[8][16].a == 255 && px[56][16].a == 0)
}

@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func partialAlphaIsPremultiplied() throws {
    let p = try render(renderer(), frame: frame([dot(32, 32, a: 0.5)], side: 64), side: 64)[32][32]
    #expect(abs(Int(p.a) - 128) <= 2 && abs(Int(p.r) - 128) <= 2 && p.r == p.g && p.g == p.b)
}

@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func instanceBufferGrows() throws {
    let r = try renderer()
    _ = try render(r, frame: frame([dot(8, 8, r: 3)], side: 256), side: 256)
    let many = (0..<500).map { dot(Float($0 % 25) * 10 + 5, Float($0 / 25) * 10 + 5, r: 3) }
    let px = try render(r, frame: frame(many, side: 256), side: 256)
    #expect(px[5][5].a == 255 && px[195][245].a == 255)      // first and last of the 500
}

@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func shadowKeepsAFlakeVisibleOnWhite() throws {
    let white = MTLClearColor(red: 1, green: 1, blue: 1, alpha: 1)
    let lit = try render(renderer(), frame: frame([dot(32, 32, r: 6)], side: 64, shadow: SnowFrame.shadowStrengthLight), side: 64, clear: white)
    let plain = try render(renderer(), frame: frame([dot(32, 32, r: 6)], side: 64, shadow: 0), side: 64, clear: white)
    #expect(lit[32][38].r < 235 && lit[32][38].b > lit[32][38].r)     // the ring just outside the disc is tinted
    #expect(plain[32][38].r == 255)                                    // without a shadow the flake is invisible on white
    #expect(lit[32][32].r == 255 && lit[32][50].r == 255)              // centre stays white, far pixels untouched
}

@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func crystalHasSixRaysAndTurns() throws {
    func alpha(rotation: Float, angle: Float, distance: Float) throws -> UInt8 {
        let f = FlakeInstance(center: SIMD2(64, 64), radius: 10, alpha: 1, rotation: rotation, crystal: 1)
        let px = try render(renderer(), frame: frame([f], side: 128), side: 128)
        return px[Int(64 + sin(angle) * distance)][Int(64 + cos(angle) * distance)].a
    }
    try (0..<6).forEach { k throws in #expect(try alpha(rotation: 0, angle: Float(k) * .pi / 3, distance: 12) > 200) }
    #expect(try alpha(rotation: 0, angle: .pi / 6, distance: 14) < 40)        // between two rays
    #expect(try alpha(rotation: .pi / 6, angle: .pi / 6, distance: 12) > 200) // turned by 30 degrees, a ray is there
    #expect(try alpha(rotation: 0, angle: 0, distance: 20) == 0)              // beyond the ray tip
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func plateFlakesFillBetweenTheRays() throws {
    func alpha(_ look: FlakeLook, angle: Float, distance: Float) throws -> UInt8 {
        let f = FlakeInstance(center: SIMD2(64.5, 64.5), radius: 10, alpha: 1, rotation: 0, crystal: 1)
        var fr = frame([f], side: 128); fr.flakeLook = look
        let px = try render(renderer(), frame: fr, side: 128)
        return px[Int(64 + sin(angle) * distance)][Int(64 + cos(angle) * distance)].a
    }
    let plate = FlakeLook(shape: .plate)
    #expect(try alpha(plate, angle: .pi / 6, distance: 5) > 200 && alpha(FlakeLook(), angle: .pi / 6, distance: 5) < 40)  // inside the hexagon, between two rays
    #expect(try alpha(plate, angle: 0, distance: 14) > 200)    // on an arm
    #expect(try alpha(plate, angle: .pi / 6, distance: 10) < 40) // past the hexagon, between two arms
    #expect(try alpha(plate, angle: 0, distance: 19) == 0)       // beyond the arm's tip
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func flakesTakeTheLooksColor() throws {
    var fr = frame([FlakeInstance(center: SIMD2(64, 64), radius: 6, alpha: 1)], side: 128)
    fr.flakeLook = FlakeLook(color: SIMD3(1, 0, 0))
    let centre = try render(renderer(), frame: fr, side: 128)[64][64]
    #expect(centre.r > 250 && centre.g < 5 && centre.b < 5 && centre.a > 250)
}

private func driftFrame(_ heights: [Float], shadow: Float = 0) -> SnowFrame {
    SnowFrame(viewportPoints: SIMD2(64, 64), shadowStrength: shadow, flakes: [],
              drift: DriftShape(heights: heights, columnWidth: 8, groundY: 48))
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func driftFillsBelowItsSurface() throws {
    let px = try render(renderer(), frame: driftFrame(Array(repeating: 10, count: 9)), side: 64)
    #expect(px[42][32].a == 255 && px[42][32].r > 240)         // just below the surface at y = 38: nearly white
    #expect(px[62][32].a == 255 && px[62][32].r < 225 && px[62][32].b > 235)   // near the bottom: cool tint
    #expect(px[30][32].a == 0)                                  // above the fade: untouched
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func driftFollowsItsProfile() throws {
    let px = try render(renderer(), frame: driftFrame((0..<9).map { Float($0) * 2.5 }), side: 64)   // 0 on the left, 20 on the right
    #expect(px[40][4].a == 0 && px[40][60].a == 255)
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func driftEdgeIsTintedOnWhite() throws {
    let white = MTLClearColor(red: 1, green: 1, blue: 1, alpha: 1)
    let px = try render(renderer(), frame: driftFrame(Array(repeating: 10, count: 9), shadow: SnowFrame.shadowStrengthLight), side: 64, clear: white)
    #expect(px[36][32].r < 240 && px[36][32].b > px[36][32].r)  // the fringe above the surface at y = 38
    #expect(px[20][32].r == 255)
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func flakesAreDrawnOverTheDrift() throws {
    var f = driftFrame(Array(repeating: 10, count: 9)); f.flakes = [dot(32, 60, r: 4)]
    #expect(try render(renderer(), frame: f, side: 64)[60][32].r == 255)   // white flake over the tinted base
}
@Test(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) func crystalWithShadowIsVisibleOnWhite() throws {
    let white = MTLClearColor(red: 1, green: 1, blue: 1, alpha: 1)
    let crystal = FlakeInstance(center: SIMD2(64, 64), radius: 10, alpha: 1, rotation: 0, crystal: 1)
    let px = try render(renderer(), frame: frame([crystal], side: 128, shadow: SnowFrame.shadowStrengthLight), side: 128, clear: white)
    #expect(px[66][72].r < 240 && px[66][72].b > px[66][72].r)   // just beside a ray: tinted by the shadow
    #expect(px[64][72].r == 255)                                   // on the ray: white
    #expect(px[10][10].r == 255)                                   // far away: untouched
}
