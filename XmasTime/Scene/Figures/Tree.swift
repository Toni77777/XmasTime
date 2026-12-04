import Foundation
import simd

nonisolated struct TreeShapes {
    var body: [ShapeVertex]
    var glow: [ShapeVertex]
}

/// The Christmas tree: the theme's tree figure about its base, the glass of the bulbs on its light strings and the
/// star's halo. Points, origin top-left, y grows downward; the tree grows toward smaller y from its base.
nonisolated enum Tree {
    /// The index of the first bulb on the light strings; the other bulbs on the strings are numbered on from it.
    private static let stringFirstIndex = 100

    static func base(layout: SceneLayout, drift: Drift) -> SIMD2<Float> {
        SIMD2(layout.treeX, layout.ground(at: layout.treeX, drift: drift) + 7 * layout.unit)
    }

    static func starCenter(base: SIMD2<Float>, unit u: Float) -> SIMD2<Float> {
        SIMD2(base.x, base.y - 186 * u)
    }

    /// The theme's string bulbs about `base`, numbered from 100. A bulb's centre is the point on the string it hangs from.
    static func stringBulbs(base: SIMD2<Float>, meshes: ThemeMeshes) -> [Bulb] {
        var result: [Bulb] = []
        result.reserveCapacity(meshes.lights.count)
        for point in meshes.lights {
            result.append(Bulb(center: base + point * meshes.unit, index: stringFirstIndex + result.count, pointsUp: false))
        }
        return result
    }

    /// The glass centre of a string bulb: the theme's tree drop below its point on the string.
    private static func glassCenter(of bulb: Bulb, meshes: ThemeMeshes) -> SIMD2<Float> {
        SIMD2(bulb.center.x, bulb.center.y + meshes.bulbs.treeDrop)
    }

    static func shapes(layout: SceneLayout, drift: Drift, time: Double, lights: LightSettings,
                       capAmount: Float, meshes: ThemeMeshes) -> TreeShapes {
        var shapes = TreeShapes(body: [], glow: [])
        append(layout: layout, drift: drift, time: time, lights: lights, capAmount: capAmount, meshes: meshes,
               body: &shapes.body, glow: &shapes.glow)
        return shapes
    }

    /// Appends what `shapes(layout:drift:time:lights:capAmount:meshes:)` returns to `body` and `glow`: the body, then
    /// the lights, both for `base(layout:drift:)`.
    static func append(layout: SceneLayout, drift: Drift, time: Double, lights: LightSettings, capAmount: Float,
                       meshes: ThemeMeshes, body: inout [ShapeVertex], glow: inout [ShapeVertex]) {
        let base = base(layout: layout, drift: drift)
        appendBody(layout: layout, base: base, capAmount: capAmount, meshes: meshes, into: &body)
        appendLights(layout: layout, base: base, time: time, lights: lights, meshes: meshes, body: &body, glow: &glow)
    }

    /// Everything that does not depend on time: the theme's tree body and the snow on it, placed at `base`.
    static func appendBody(layout: SceneLayout, base: SIMD2<Float>, capAmount: Float, meshes: ThemeMeshes,
                           into body: inout [ShapeVertex]) {
        guard layout.unit > 0 else { return }
        meshes.tree.append(at: base, capAmount: capAmount, snowOutline: meshes.colors.snowOutline, into: &body)
    }

    /// What changes every frame: the theme's glass on the string bulbs, their glow and the star's halo in the theme's
    /// colour. The bulbs hang clear of the tier above them and of the star, so they may be drawn after the whole body.
    static func appendLights(layout: SceneLayout, base: SIMD2<Float>, time: Double, lights: LightSettings,
                             haloScale: Float = 1, meshes: ThemeMeshes, body: inout [ShapeVertex], glow: inout [ShapeVertex]) {
        let u = layout.unit
        guard u > 0 else { return }
        for bulb in stringBulbs(base: base, meshes: meshes) {
            let b = lights.brightness(index: bulb.index, time: time)
            let c = lights.color(index: bulb.index)
            let center = glassCenter(of: bulb, meshes: meshes)
            Garland.appendBulbGlass(to: &body, at: center, glass: meshes.bulbs.treeGlass, highlight: meshes.bulbs.treeHighlight,
                                    flipped: false, color: c, brightness: b)
            Garland.appendBulbGlow(to: &glow, center: center, radius: (9 + 15 * b) * u * 0.7, color: c, brightness: b)
        }

        let star = starCenter(base: base, unit: u)
        let haloRadius = 30 * u * haloScale * Float(1 + 0.12 * sin(2.4 * time))
        let halo = meshes.colors.halo
        ShapeMesh.fan(center: star, radius: haloRadius, segments: 24,
                      paint: .radial(center: star, radius: haloRadius, inner: SIMD4(halo, 0.75), outer: SIMD4(halo, 0)),
                      into: &glow)
    }
}
