import CoreGraphics
import simd
import Testing
@testable import XmasTime

private func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGPath { CGPath(rect: CGRect(x: x, y: y, width: w, height: h), transform: nil) }
private let blue = SIMD4<Float>.rgb(0x2050A0)

@Test func aFigureIsBuiltAtItsUnitAndPlacedAtItsAnchor() {
    let paint = Paint.linear(from: SIMD2(0, -10), to: SIMD2(0, 0), start: blue, end: .rgb(0xFFFFFF))
    let mesh = FigureMesh(ThemeFigure(layers: [FigureLayer(shapes: [.fill(rect(-5, -10, 10, 10), paint: paint)])]), unit: 2)
    var placed: [ShapeVertex] = []
    mesh.append(at: SIMD2(100, 50), capAmount: 0, snowOutline: blue, into: &placed)
    let direct = ShapeMesh.fill(rect(90, 30, 20, 20), paint: .linear(from: SIMD2(100, 30), to: SIMD2(100, 50), start: blue, end: .rgb(0xFFFFFF)))
    #expect(placed.count == direct.count)
    #expect(zip(placed, direct).allSatisfy { simd_distance($0.position, $1.position) < 0.001 && simd_distance($0.geometry, $1.geometry) < 0.001 })
}
@Test func aLayerTurnsAboutTheAnchor() {
    let mesh = FigureMesh(ThemeFigure(layers: [FigureLayer(angle: .pi / 2, shapes: [.fill(rect(0, -1, 10, 2), paint: .solid(blue))])]), unit: 1)
    var v: [ShapeVertex] = []; mesh.append(at: .zero, capAmount: 0, snowOutline: blue, into: &v)
    let inner = v.filter { $0.coverage == 1 }.map(\.position)
    #expect(!inner.isEmpty && inner.allSatisfy { abs($0.x) <= 1.01 && $0.y >= -0.01 && $0.y <= 10.01 })
}
@Test func snowFollowsTheCap() {
    func count(_ snow: [SnowPlace], _ cap: Float) -> Int {
        var v: [ShapeVertex] = []
        FigureMesh(ThemeFigure(layers: [FigureLayer(shapes: [], snow: snow)]), unit: 1.5).append(at: SIMD2(50, 50), capAmount: cap, snowOutline: blue, into: &v)
        return v.count
    }
    let outlined = SnowPlace.lump(x: -10, y: 0, width: 20, height: 20, outlined: true), plain = SnowPlace.lump(x: -10, y: 0, width: 20, height: 20, outlined: false)
    let ridge = SnowPlace.ridge(from: SIMD2(0, -20), control: SIMD2(5, -10), to: SIMD2(10, 0), reach: 0.7, thickness: 6, inward: SIMD2(-1, 0))
    #expect(count([outlined, plain, ridge], 0) == 0)
    #expect(count([ridge], 0.02) == 0 && count([plain], 0.02) == 0 && count([ridge], 0.03) > 0 && count([plain], 0.03) > 0)
    #expect(count([outlined], 0.02) > 0 && count([outlined], 1) > count([outlined], 0.02))   // only SnowCap's 0.4-point floor
}
@Test func aZeroUnitBuildsNothing() {
    #expect(FigureMesh(ThemeFigure(layers: [FigureLayer(shapes: [.stroke([.zero, SIMD2(10, 0)], width: 2, paint: .solid(blue))])]), unit: 0).isEmpty)
}

/// A unit other than 1, so a length the mesh forgets to scale shows.
private let u: Float = 1.37
private let anchor = SIMD2<Float>(100, 50)
private func scaled(_ p: SIMD2<Float>) -> SIMD2<Float> { anchor + p * u }
private func scaled(_ path: CGPath) -> CGPath {
    var transform = CGAffineTransform(translationX: CGFloat(anchor.x), y: CGFloat(anchor.y)).scaledBy(x: CGFloat(u), y: CGFloat(u))
    return path.copy(using: &transform)!
}
/// The layers built for `u` and placed at `anchor`.
private func placed(_ layers: [FigureLayer], capAmount: Float = 0) -> [ShapeVertex] {
    var v: [ShapeVertex] = []
    FigureMesh(ThemeFigure(layers: layers), unit: u).append(at: anchor, capAmount: capAmount, snowOutline: blue, into: &v)
    return v
}
/// The same vertices in the same order, positions and paint points within 0.001.
private func same(_ a: [ShapeVertex], _ b: [ShapeVertex]) -> Bool {
    !a.isEmpty && a.count == b.count && zip(a, b).allSatisfy {
        simd_distance($0.position, $1.position) < 0.001 && $0.coverage == $1.coverage && $0.kind == $1.kind
            && $0.colorA == $1.colorA && $0.colorB == $1.colorB && simd_distance($0.geometry, $1.geometry) < 0.001
    }
}

@Test func anOutlinedFillStrokesEachRingAtTheScaledWidth() {
    let path = CGMutablePath()
    path.addPath(rect(-10, -8, 8, 8)); path.addPath(rect(2, -6, 6, 6))
    let outline = ThemeOutline(width: 1.5, color: .rgb(0x123A5C))
    var direct: [ShapeVertex] = []
    ShapeMesh.polygons(from: scaled(path)).forEach { ring in                                    // each ring filled, then stroked closed
        ShapeMesh.fill(ring, paint: .solid(blue), into: &direct)
        ShapeMesh.stroke(ring, width: 1.5 * u, paint: .solid(outline.color), closed: true, into: &direct)
    }
    #expect(ShapeMesh.polygons(from: path).count == 2)
    #expect(same(placed([FigureLayer(shapes: [.fill(path, paint: .solid(blue), outline: outline)])]), direct))
}
@Test func aStrokeIsDrawnAtTheScaledWidthOpenOrClosed() {
    let points: [SIMD2<Float>] = [SIMD2(-10, -5), SIMD2(10, -5), SIMD2(10, 5), SIMD2(-10, 5)]
    let paint = Paint.linear(from: SIMD2(0, -5), to: SIMD2(0, 5), start: blue, end: .rgb(0xFFFFFF))
    let placedPaint = Paint.linear(from: scaled(SIMD2(0, -5)), to: scaled(SIMD2(0, 5)), start: blue, end: .rgb(0xFFFFFF))
    let open = placed([FigureLayer(shapes: [.stroke(points, width: 2, paint: paint)])])
    let closed = placed([FigureLayer(shapes: [.stroke(points, width: 2, paint: paint, closed: true)])])
    #expect(same(open, ShapeMesh.stroke(points.map(scaled), width: 2 * u, paint: placedPaint)))
    #expect(same(closed, ShapeMesh.stroke(points.map(scaled), width: 2 * u, paint: placedPaint, closed: true)))
    #expect(closed.count != open.count)                                                         // the piece back to the first point, no end dots
}
@Test func aRadialPaintsRadiusIsScaledByTheUnit() {
    let paint = Paint.radial(center: SIMD2(-2, -6), radius: 9, inner: .rgb(0xFFFFFF), outer: blue)
    let direct = ShapeMesh.fill(scaled(rect(-5, -10, 10, 10)), paint: .radial(center: scaled(SIMD2(-2, -6)), radius: 9 * u, inner: .rgb(0xFFFFFF), outer: blue))
    #expect(same(placed([FigureLayer(shapes: [.fill(rect(-5, -10, 10, 10), paint: paint)])]), direct))
}
@Test func snowOnATurnedLayerTurnsWithIt() {
    let angle: Float = 0.3
    // An outlined lump lands where ScenePaths puts it in the layer's turned frame.
    var lump: [ShapeVertex] = []
    ScenePaths.snowLump(x: -10 * u, y: -20 * u, width: 20 * u, height: 0.8 * 5 * u, outlineWidth: u, color: blue,
                        in: ScenePaths.frame(origin: anchor, angle: angle), into: &lump)
    #expect(same(placed([FigureLayer(angle: angle, shapes: [], snow: [.lump(x: -10, y: -20, width: 20, height: 5, outlined: true)])], capAmount: 0.8), lump))
    // A ridge lands where the same ridge turned by hand lands on a straight layer.
    func turned(_ p: SIMD2<Float>) -> SIMD2<Float> { SIMD2(p.x * cos(angle) - p.y * sin(angle), p.x * sin(angle) + p.y * cos(angle)) }
    let ridge = SnowPlace.ridge(from: SIMD2(0, -40), control: SIMD2(12, -20), to: SIMD2(30, 0), reach: 0.7, thickness: 6, inward: SIMD2(-1, 0))
    let byHand = SnowPlace.ridge(from: turned(SIMD2(0, -40)), control: turned(SIMD2(12, -20)), to: turned(SIMD2(30, 0)), reach: 0.7, thickness: 6,
                                 inward: turned(SIMD2(-1, 0)))
    #expect(same(placed([FigureLayer(angle: angle, shapes: [], snow: [ridge])], capAmount: 0.8), placed([FigureLayer(shapes: [], snow: [byHand])], capAmount: 0.8)))
}
@Test func aRidgeGrowsTowardItsInwardSide() {
    // Along a straight line from 40 units above the anchor down to it, out to half of the line.
    func inside(_ inward: SIMD2<Float>) -> [SIMD2<Float>] {
        let ridge = SnowPlace.ridge(from: SIMD2(0, -40), control: SIMD2(0, -20), to: .zero, reach: 0.5, thickness: 6, inward: inward)
        return placed([FigureLayer(shapes: [], snow: [ridge])], capAmount: 1).filter { $0.coverage == 1 }.map { $0.position - anchor }
    }
    let left = inside(SIMD2(-1, 0)), right = inside(SIMD2(1, 0))
    #expect(!left.isEmpty && left.allSatisfy { $0.x <= 0.001 } && left.map(\.x).min()! < -5 * u)
    #expect(!right.isEmpty && right.allSatisfy { $0.x >= -0.001 } && right.map(\.x).max()! > 5 * u)
    #expect(abs(left.map(\.y).min()! + 40 * u) < 0.001 && abs(left.map(\.y).max()! + 20 * u) < 0.001)
}
@Test func eachLayersSnowIsDrawnRightAfterIt() {
    let first = FigureLayer(shapes: [.fill(rect(-8, -10, 16, 10), paint: .solid(blue))], snow: [.lump(x: -6, y: -10, width: 12, height: 4, outlined: true)])
    let second = FigureLayer(angle: 0.2, shapes: [.fill(rect(-4, -24, 8, 14), paint: .solid(.rgb(0xFFD24D)))],
                             snow: [.lump(x: -3, y: -24, width: 6, height: 3, outlined: true)])
    #expect(placed([first], capAmount: 1).count > placed([first]).count && placed([second], capAmount: 1).count > placed([second]).count)
    #expect(placed([first, second], capAmount: 1) == placed([first], capAmount: 1) + placed([second], capAmount: 1))
}
