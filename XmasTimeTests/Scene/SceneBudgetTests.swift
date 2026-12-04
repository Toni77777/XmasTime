import simd
import Testing
@testable import XmasTime

private func sceneVertexCount(capAmount: Float, theme: ThemeID) -> Int {
    let layout = SceneLayout(size: SIMD2(1512, 945)), drift = Drift(width: 1512, seed: 1), lights = LightSettings()
    let lifts = [Float](repeating: 0, count: max(0, Garland.anchors(layout: layout).count - 1))
    let meshes = ThemeMeshes(theme: theme, unit: layout.unit)
    let garland = Garland.shapes(layout: layout, time: 1, wind: 8, lifts: lifts, lights: lights, look: meshes.garlandLook(isDark: false))
    let tree = Tree.shapes(layout: layout, drift: drift, time: 1, lights: lights, capAmount: capAmount, meshes: meshes)
    let pose = SnowmanPose(look: SceneState.restingLook, waveAngle: 0, blink: false, windLean: 0.2)
    let snowman = Snowman.shapes(layout: layout, drift: drift, pose: pose, time: 1, capAmount: capAmount, meshes: meshes)
    let sign = Sign.shapes(layout: layout, drift: drift, capAmount: capAmount, meshes: meshes)
    return garland.wire.count + garland.glow.count + tree.body.count + tree.glow.count + snowman.count + sign.count
}

@Test func theWholeSceneStaysWithinItsVertexBudget() {
    ThemeID.allCases.forEach { id in
        #expect(sceneVertexCount(capAmount: 0, theme: id) < 42_000, "\(id)")      // 95 000 before the geometry was thinned
        #expect(sceneVertexCount(capAmount: 1, theme: id) < 50_000, "\(id)")      // 117 000 before
    }
}
