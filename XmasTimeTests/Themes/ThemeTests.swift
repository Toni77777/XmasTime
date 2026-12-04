import CoreGraphics
import Foundation
import simd
import Testing
@testable import XmasTime

/// The box of the points, each grown by half of `width`.
private func bounds(of points: [SIMD2<Float>], width: Float) -> CGRect {
    let half = CGFloat(width) / 2
    return points.reduce(CGRect.null) { $0.union(CGRect(x: CGFloat($1.x) - half, y: CGFloat($1.y) - half, width: 2 * half, height: 2 * half)) }
}
/// The box of one shape: its path's box grown by half its outline, or its points grown by half its width.
private func bounds(of shape: ThemeShape) -> CGRect {
    switch shape {
    case .fill(let path, _, let outline):
        let half = CGFloat(outline?.width ?? 0) / 2
        return path.boundingBoxOfPath.insetBy(dx: -half, dy: -half)
    case .stroke(let points, let width, _, _):
        return bounds(of: points, width: width)
    }
}
/// The box of every shape of the figure, turned by its layer, snow left out.
func bounds(of figure: ThemeFigure) -> CGRect {
    figure.layers.reduce(CGRect.null) { box, layer in
        layer.shapes.reduce(box) { $0.union(bounds(of: $1).applying(CGAffineTransform(rotationAngle: CGFloat(layer.angle)))) }
    }
}
private func colors(of paint: Paint) -> [SIMD4<Float>] {
    switch paint {
    case .solid(let color): [color]
    case .linear(_, _, let start, let end): [start, end]
    case .radial(_, _, let inner, let outer): [inner, outer]
    }
}
/// Every colour of every paint and outline with alpha 0.5 or more, as straight RGB.
func colors(of figure: ThemeFigure) -> [SIMD3<Float>] {
    let all = figure.layers.flatMap(\.shapes).flatMap { shape -> [SIMD4<Float>] in
        switch shape {
        case .fill(_, let paint, let outline): colors(of: paint) + (outline.map { [$0.color] } ?? [])
        case .stroke(_, _, let paint, _): colors(of: paint)
        }
    }
    return all.filter { $0.w >= 0.5 }.map { SIMD3($0.x, $0.y, $0.z) }
}
/// WCAG contrast ratio of two straight sRGB colours.
func contrast(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> Float {
    func linear(_ v: Float) -> Float { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
    func luminance(_ c: SIMD3<Float>) -> Float { 0.2126 * linear(c.x) + 0.7152 * linear(c.y) + 0.0722 * linear(c.z) }
    let la = luminance(a), lb = luminance(b)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
}

@Test func everyThemeHasItsCounts() {
    ThemeID.allCases.forEach { id in
        let t = id.theme
        #expect(t.tree.ornaments.count == Ornaments.count && t.gifts.count == 3 && !t.tree.lights.isEmpty && !t.snowman.leftArm.isEmpty && !t.snowman.rightArm.isEmpty, "\(id)")
    }
}
@Test func everyThemeStaysInsideTheFootprint() {
    ThemeID.allCases.forEach { id in
        let t = id.theme, tree = CGRect(x: -80, y: -202, width: 160, height: 202)
        #expect(tree.contains(bounds(of: t.tree.body)), "\(id) tree body")
        t.tree.ornaments.enumerated().forEach { i, p in
            let reach = CGFloat(p.radius + 1.6)                                                // the ball, its cap above it and its shadow
            #expect(tree.contains(CGRect(x: CGFloat(p.center.x) - reach, y: CGFloat(p.center.y) - reach, width: 2 * reach, height: 2 * reach)), "\(id) ornament \(i)")
        }
        t.tree.lights.enumerated().forEach { i, light in
            #expect(tree.contains(t.bulb.treeGlass.boundingBoxOfPath.offsetBy(dx: CGFloat(light.x), dy: CGFloat(light.y + t.bulb.treeDrop))), "\(id) light \(i)")
        }
        [("back", t.snowman.back), ("front", t.snowman.front), ("scarf", t.snowman.scarf)].forEach { name, figure in
            #expect(CGRect(x: -40, y: -112, width: 80, height: 119).contains(bounds(of: figure)), "\(id) snowman \(name)")
        }
        #expect(CGRect(x: -22, y: -28, width: 44, height: 34).contains(bounds(of: ThemeFigure(layers: [t.snowman.hat]))), "\(id) hat")
        [("left arm", t.snowman.leftArm, CGRect(x: -2, y: -12, width: 34, height: 24)),
         ("right arm", t.snowman.rightArm, CGRect(x: -2, y: -8, width: 30, height: 16))].forEach { name, pieces, box in
            pieces.forEach { #expect(box.contains(bounds(of: $0.points, width: $0.width)), "\(id) \(name)") }
        }
        let sign = t.sign
        #expect(CGRect(x: -62, y: -32, width: 124, height: 107).contains(bounds(of: ThemeFigure(layers: [FigureLayer(shapes: sign.stake), FigureLayer(angle: sign.tilt, shapes: sign.board)]))), "\(id) sign")
        #expect(bounds(of: ThemeFigure(layers: [FigureLayer(shapes: sign.board)])).contains(CGRect(x: -54, y: -22, width: 108, height: 44)), "\(id) sign board must cover the text box")
        t.gifts.enumerated().forEach { i, gift in
            #expect(gift.left >= -60 && gift.left + gift.width <= 60, "\(id) gift \(i) place")
            #expect(CGRect(x: -1, y: -32, width: CGFloat(gift.width) + 2, height: 33).contains(bounds(of: gift.figure)), "\(id) gift \(i)")
        }
        [("glass", t.bulb.glass), ("highlight", t.bulb.highlight)].forEach { name, path in
            #expect(CGRect(x: -5, y: -7.5, width: 10, height: 15).contains(path.boundingBoxOfPath), "\(id) bulb \(name)")
        }
        [("glass", t.bulb.treeGlass), ("highlight", t.bulb.treeHighlight)].forEach { name, path in
            #expect(CGRect(x: -3.5, y: -5, width: 7, height: 10).contains(path.boundingBoxOfPath), "\(id) tree bulb \(name)")
        }
    }
}
@Test func everyThemesSignSnowRestsOnItsBoard() {
    ThemeID.allCases.forEach { id in
        let sign = id.theme.sign
        // The board's filled shapes, each grown by half its outline.
        let fills: [(path: CGPath, outline: CGFloat)] = sign.board.compactMap { shape in
            guard case .fill(let path, _, let outline) = shape else { return nil }
            return (path, CGFloat(outline?.width ?? 0))
        }
        func onTheBoard(_ x: Float, _ y: Float) -> Bool {
            let p = CGPoint(x: CGFloat(x), y: CGFloat(y))
            return fills.contains { $0.path.contains(p) || ($0.outline > 0 && $0.path.copy(strokingWithWidth: $0.outline, lineCap: .butt, lineJoin: .miter, miterLimit: 10).contains(p)) }
        }
        let lumps = sign.boardSnow.compactMap { place -> (x: Float, y: Float, width: Float)? in
            guard case .lump(let x, let y, let width, _, _) = place else { return nil }
            return (x, y, width)
        }
        #expect(!lumps.isEmpty && lumps.allSatisfy { onTheBoard($0.x, $0.y) && onTheBoard($0.x + $0.width, $0.y) }, "\(id): both ends of each lump's base")
    }
}
@Test func bulbGlassKeepsItsVertexCountAtEveryScreenHeight() {
    ThemeID.allCases.forEach { id in
        let low = ThemeMeshes(theme: id, unit: SceneLayout(size: SIMD2(1512, 945)).unit).bulbs, high = ThemeMeshes(theme: id, unit: SceneLayout(size: SIMD2(3840, 2160)).unit).bulbs
        #expect(!low.glass.isEmpty && !low.treeGlass.isEmpty && low.glass.count == high.glass.count && low.treeGlass.count == high.treeGlass.count, "\(id) glass")
        #expect(!low.highlight.isEmpty && !low.treeHighlight.isEmpty && low.highlight.count == high.highlight.count && low.treeHighlight.count == high.treeHighlight.count, "\(id) highlight")
    }
}
@Test func everyFigureReadsOnWhiteAndOnBlack() {
    ThemeID.allCases.forEach { id in
        let t = id.theme
        let groups: [(String, [SIMD3<Float>])] = [("tree", colors(of: t.tree.body)),
                                                  ("snowman", [t.snowman.back, t.snowman.front, t.snowman.scarf, ThemeFigure(layers: [t.snowman.hat])].flatMap(colors(of:))),
                                                  ("sign", colors(of: ThemeFigure(layers: [FigureLayer(shapes: t.sign.stake + t.sign.board)])))]
            + t.gifts.enumerated().map { ("gift \($0.offset)", colors(of: $0.element.figure)) }
        groups.forEach { name, list in
            #expect(list.contains { contrast($0, SIMD3(1, 1, 1)) >= 3 } && list.contains { contrast($0, SIMD3(0, 0, 0)) >= 3 }, "\(id) \(name)")
        }
    }
}
@Test func frostIsClearlyDifferent() {
    #expect(FrostTheme.flakes.shape != ClassicTheme.flakes.shape)
    func palette(_ t: any SceneTheme.Type) -> Set<SIMD3<Float>> {
        Set(([t.tree.body, ThemeFigure(layers: [FigureLayer(shapes: t.sign.board)])] + t.gifts.map(\.figure)).flatMap(colors(of:)))
    }
    let frost = palette(FrostTheme.self).subtracting([SIMD3(1, 1, 1)])
    #expect(!frost.isEmpty && palette(ClassicTheme.self).isDisjoint(with: frost))
}
@Test func frostDrawsItsOwnScene() {
    let layout = SceneLayout(size: SIMD2(1512, 945)), drift = Drift(width: 1512, seed: 1)
    var classic: [ShapeVertex] = [], frost: [ShapeVertex] = [], a = SceneCache(), b = SceneCache()
    _ = a.appendStatic(layout: layout, drift: drift, capAmount: 1, ornaments: 24, gifts: 3, meshes: ThemeMeshes(theme: .classic, unit: layout.unit), into: &classic)
    _ = b.appendStatic(layout: layout, drift: drift, capAmount: 1, ornaments: 24, gifts: 3, meshes: ThemeMeshes(theme: .frost, unit: layout.unit), into: &frost)
    #expect(!frost.isEmpty && frost != classic)
}
