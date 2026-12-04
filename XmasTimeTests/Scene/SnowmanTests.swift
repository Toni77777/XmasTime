import simd
import Testing
@testable import XmasTime

private let layout = SceneLayout(size: SIMD2(1512, 864))
private let u: Float = 864.0 / 690
private let drift = Drift(width: 1512, seed: 1)
private let meshes = ThemeMeshes(theme: .classic, unit: layout.unit)
private func pose(look: SIMD2<Float> = SceneState.restingLook, wave: Float = 0, blink: Bool = false, lean: Float = 0) -> SnowmanPose {
    SnowmanPose(look: look, waveAngle: wave, blink: blink, windLean: lean)
}

@Test func theSnowmanIsStackedFromTheGroundUp() {
    let b = Snowman.body(layout: layout, drift: drift)
    #expect(abs(b.foot.x - layout.snowmanX) < 0.001 && abs(b.foot.y - (864 + 6 * u)) < 0.001)
    #expect(b.radii == SIMD3<Float>(33, 24, 17) * u)
    #expect(abs(b.bottom.y - (b.foot.y - 0.82 * 33 * u)) < 0.001)
    #expect(abs(b.middle.y - (b.bottom.y - (0.72 * 33 + 0.62 * 24) * u)) < 0.001)
    #expect(abs(b.head.y - (b.middle.y - (0.7 * 24 + 0.62 * 17) * u)) < 0.001)
    #expect(b.head.y < b.middle.y && b.middle.y < b.bottom.y && b.bottom.x == b.head.x)
}
@Test func poseComesFromTheStateAndTheClock() {
    var state = SceneState(seed: 4)
    #expect(Snowman.pose(state: state, time: 0.05, wind: 0).blink && Snowman.pose(state: state, time: 1, wind: 0).blink == false)
    #expect(Snowman.pose(state: state, time: 4.25, wind: 0).blink)
    #expect(Snowman.pose(state: state, time: 1, wind: 100).windLean == 1 && Snowman.pose(state: state, time: 1, wind: -20).windLean == -0.5)
    #expect(Snowman.pose(state: state, time: 1, wind: 0).waveAngle == 0 && Snowman.pose(state: state, time: 1, wind: 0).look == SceneState.restingLook)
    let start = state.nextWave
    state.advance(dt: 1.0 / 60, time: start, intensity: 0, liftTargets: [], lookTarget: nil)
    let waving = Snowman.pose(state: state, time: start + 0.2, wind: 0)
    #expect(abs(waving.waveAngle - sin(Float(0.2 * 9)) * 0.38) < 0.0001)
    #expect(Snowman.leftArmAngle(pose: waving, time: start + 0.2) == -2.55 + waving.waveAngle)
    #expect(abs(Snowman.leftArmAngle(pose: pose(), time: 0) + 2.55) < 0.0001)
}
@Test func theNoseFollowsTheLook() {
    let b = Snowman.body(layout: layout, drift: drift)
    let left = Snowman.nose(body: b, pose: pose(look: SIMD2(-5, 0)), unit: u)
    let right = Snowman.nose(body: b, pose: pose(look: SIMD2(5, 0)), unit: u)
    #expect(left.count == 3 && left[1].x < left[0].x - 14 * u && right[1].x > right[0].x + 14 * u)
    let ahead = Snowman.nose(body: b, pose: pose(look: .zero), unit: u)
    #expect(abs(ahead[1].x - ahead[0].x) < 0.001)                                           // facing us: the nose points at the viewer
}
@Test func theScarfFliesWithTheWind() {
    let b = Snowman.body(layout: layout, drift: drift)
    let calm = Snowman.scarfTail(body: b, pose: pose(), time: 0, unit: u)
    let east = Snowman.scarfTail(body: b, pose: pose(lean: 1), time: 0, unit: u)
    let west = Snowman.scarfTail(body: b, pose: pose(lean: -1), time: 0, unit: u)
    #expect(east.to.x > calm.to.x + 15 * u && west.to.x < calm.to.x - 15 * u)
    #expect(east.to.y < calm.to.y - 8 * u)                                                  // a flying tail hangs less
    #expect(abs(calm.to.y - calm.from.y - 25 * u) < 0.001)
}
@Test func theWholeSnowmanFitsItsBox() {
    let b = Snowman.body(layout: layout, drift: drift)
    let v = Snowman.shapes(layout: layout, drift: drift, pose: pose(), time: 1, capAmount: 0, meshes: meshes)
    let xs = v.map(\.position.x), ys = v.map(\.position.y)
    #expect(xs.min()! > b.foot.x - 62 * u && xs.max()! < b.foot.x + 60 * u && xs.max()! < 1512)
    #expect(ys.max()! < b.bottom.y + b.radii.x + 2 && ys.min()! > b.head.y - 45 * u)       // the bottom ball sinks a little below its foot point
    #expect(v.contains { $0.colorA == SIMD4<Float>.rgb(0xFF8C2E) } && v.contains { $0.colorA == SIMD4<Float>.rgb(0xD7263D) })
}
@Test func ballsHaveAnOutline() {
    let v = Snowman.shapes(layout: layout, drift: drift, pose: pose(), time: 1, capAmount: 0, meshes: meshes)
    let outline = SIMD4<Float>(125.0 / 255, 152.0 / 255, 195.0 / 255, 1) * 0.45
    #expect(v.filter { simd_distance($0.colorA, outline) < 0.001 }.count > 3 * 32 * 6)      // three balls, 32 segments each
    #expect(v[0].kind == 2)                                                                  // the bottom ball comes first and is shaded
}
@Test func blinkingAndSnowChangeTheDrawing() {
    let open = Snowman.shapes(layout: layout, drift: drift, pose: pose(), time: 1, capAmount: 0, meshes: meshes)
    let shut = Snowman.shapes(layout: layout, drift: drift, pose: pose(blink: true), time: 1, capAmount: 0, meshes: meshes)
    let snowy = Snowman.shapes(layout: layout, drift: drift, pose: pose(), time: 1, capAmount: 1, meshes: meshes)
    #expect(open.count != shut.count && snowy.count > open.count)
}
@Test func appendingASnowmanKeepsWhatIsThere() {
    let whole = Snowman.shapes(layout: layout, drift: drift, pose: pose(), time: 2, capAmount: 0.5, meshes: meshes)
    var v = Array(whole.prefix(3))
    Snowman.append(layout: layout, drift: drift, pose: pose(), time: 2, capAmount: 0.5, meshes: meshes, into: &v)
    #expect(v == Array(whole.prefix(3)) + whole)
}
@Test func motionStaysSmoothAfterManyDays() {
    let body = Snowman.body(layout: layout, drift: drift), start = 1_000_000.0          // more than eleven days
    let frames = (0..<60).map { start + Double($0) / 60 }
    let tips = Set(frames.map { Snowman.scarfTail(body: body, pose: pose(lean: 0.2), time: $0, unit: u).to.x })
    let arms = Set(frames.map { Snowman.leftArmAngle(pose: pose(), time: $0) })
    #expect(tips.count >= 50 && arms.count >= 50)                                        // a new position in almost every frame
}
