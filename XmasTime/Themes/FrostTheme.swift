import CoreGraphics
import Foundation
import simd

/// Ice and deep blue: straight-sided tiers with saw-tooth hems and a six-pointed star, an ice plaque tilted the other
/// way, ice-and-lilac gifts, a snowman in a knitted beanie and a blue scarf, icicle bulbs and stellar-plate flakes.
/// Every figure has a navy part or outline for white wallpapers and a pale part for black ones.
nonisolated enum FrostTheme: SceneTheme {
    static var flakes: FlakeLook { FlakeLook(shape: .plate, color: SIMD3(0.90, 0.96, 1.0)) }

    static var colors: ThemeColors {
        ThemeColors(snowOutline: .rgb(edge, alpha: 0.5), ornamentCap: .rgb(silver),
                    signText: .rgb(0x15324F), signShadow: .rgb(0xFFFFFF, alpha: 0.7),
                    wire: .rgb(0x7F93A8), darkWire: .rgb(0x5C6E82), halo: SIMD3(0xCF, 0xE8, 0xFF) / 255,
                    scarf: .rgb(glacier), face: .rgb(0x15324F), nose: .rgb(0xFF8C2E))
    }

    static var tree: TreeFigure {
        TreeFigure(body: ThemeFigure(layers: [trunk] + tierLayers + [star]), lights: lights,
                   ornaments: Ornaments.places(tiers: tiers, colors: [ice, frostBlue, glacier, silver, lilac, deep]))
    }

    /// An ice plaque with round corners and a white border inside its edge, tilted the other way from Classic's board.
    /// Its snow is narrower than Classic's, so the lump's base ends where the round corners still reach it.
    static var sign: SignFigure {
        let plaque = Paint.linear(from: SIMD2(0, -24), to: SIMD2(0, 24), start: .rgb(0xDDEFFF), end: .rgb(frostBlue))
        let border = ThemeShape.stroke(roundedRing(-52, -19, 104, 38, radius: 9), width: 1, paint: .solid(.rgb(0xFFFFFF, alpha: 0.8)),
                                       closed: true)
        return SignFigure(tilt: 0.03,
                          stake: [.fill(ThemeParts.rectangle(-3.5, 0, 7, 74), paint: .solid(.rgb(slate)))],
                          board: [.fill(ThemeParts.roundedRect(-57, -24, 114, 48, radius: 14), paint: plaque,
                                        outline: ThemeOutline(width: 1.5, color: .rgb(edge))),
                                  border],
                          boardSnow: [.lump(x: -49, y: -23, width: 98, height: 7, outlined: true)])
    }

    /// Classic's three gifts in glacier and ice, ice and lilac, and lilac and ice. Each box is outlined in navy at 0.7, so
    /// even over white the outline alone has a contrast above 3.
    static var gifts: [GiftFigure] {
        let boxes: [(left: Float, width: Float, height: Float, box: UInt32, ribbon: UInt32)] =
            [(-50, 27, 20, glacier, ice), (33, 22, 25, ice, lilac), (-14, 19, 15, lilac, ice)]
        let outline = ThemeOutline(width: 1, color: .rgb(edge, alpha: 0.7))
        return boxes.map { g in
            let figure = ThemeParts.wrappedGift(width: g.width, height: g.height, box: .solid(.rgb(g.box)), ribbon: .solid(.rgb(g.ribbon)),
                                                outline: outline)
            return GiftFigure(left: g.left, width: g.width, figure: figure)
        }
    }

    /// Three snowballs shaded to pale blue and outlined in navy, glacier diamond buttons, a glacier band round the neck,
    /// a knitted beanie, and slate stick arms 30 and 26 units long.
    static var snowman: SnowmanFigure {
        let body = Snowman.body(foot: .zero, unit: 1), r = body.radii
        let glacierPaint = Paint.solid(.rgb(glacier))
        let buttons: [ThemeShape] = (0..<3).map { k in
            let c = SIMD2(0, body.middle.y - 0.45 * r.y + Float(k) * 0.45 * r.y)
            let diamond = ThemeParts.polygon([c + SIMD2(0, -2.8), c + SIMD2(2.2, 0), c + SIMD2(0, 2.8), c + SIMD2(-2.2, 0)])
            return .fill(diamond, paint: glacierPaint)
        }
        let neck = body.head.y + 0.8 * r.z
        let band = ThemeShape.stroke(ShapeMesh.curve(from: SIMD2(-0.86 * r.z, neck - 3), control: SIMD2(0, neck + 6),
                                                     to: SIMD2(0.86 * r.z, neck - 3)),
                                     width: 7.5, paint: .solid(colors.scarf))
        let front = [ball(body.middle, radius: r.y)] + buttons + [ball(body.head, radius: r.z)]
        return SnowmanFigure(back: ThemeFigure(layers: [FigureLayer(shapes: [ball(body.bottom, radius: r.x)])]),
                             front: ThemeFigure(layers: [FigureLayer(shapes: front)]),
                             scarf: ThemeFigure(layers: [FigureLayer(shapes: [band])]),
                             hat: beanie, leftArm: ThemeParts.stickArm(length: 30, color: .rgb(slate)),
                             rightArm: ThemeParts.stickArm(length: 26, color: .rgb(slate)))
    }

    /// Icicles, round at the top by the socket and pointed at the bottom: 6.4 × 12.4 units on the garland and 0.68 of
    /// that on the tree, 18 points whatever the unit.
    static var bulb: BulbFigure {
        BulbFigure(glass: icicle(scale: 1), highlight: highlight(scale: 1),
                   treeGlass: icicle(scale: 0.68), treeHighlight: highlight(scale: 0.68),
                   drop: 7.4, treeDrop: 2)
    }

    // MARK: The palette, 0xRRGGBB

    private static var ice: UInt32 { 0xEAF6FF }
    private static var frostBlue: UInt32 { 0x9CCBEA }
    private static var glacier: UInt32 { 0x5FA8D3 }
    private static var deep: UInt32 { 0x1F5F8B }
    /// The tiers' outline.
    private static var navy: UInt32 { 0x123A5C }
    /// Every other outline, and the outline of the snow on the figures.
    private static var edge: UInt32 { 0x2C5A85 }
    private static var silver: UInt32 { 0xC4D3E0 }
    private static var slate: UInt32 { 0x4A5A6A }
    private static var lilac: UInt32 { 0x8E7CC3 }

    // MARK: The tree

    /// From the ground up: the bottom of each tier above the base, its height, its half-width.
    private static var tiers: [(bottom: Float, height: Float, halfWidth: Float)] {
        [(22, 66, 70), (60, 62, 56), (98, 56, 42), (134, 52, 28)]
    }

    private static var trunk: FigureLayer {
        FigureLayer(shapes: [.fill(ThemeParts.rectangle(-7, -28, 14, 28), paint: .solid(.rgb(slate)))])
    }

    /// Each tier outlined in navy with snow along both sides, and after each of the lower three its light string.
    private static var tierLayers: [FigureLayer] {
        let outline = ThemeOutline(width: 1, color: .rgb(navy, alpha: 0.5)), stringPaint = Paint.solid(.rgb(silver, alpha: 0.9))
        return tiers.enumerated().flatMap { i, t in
            let yB = -t.bottom, yTop = -(t.bottom + t.height)
            let fill = Paint.linear(from: SIMD2(0, yTop), to: SIMD2(0, yB + 8), start: .rgb(glacier), end: .rgb(deep))
            // From the apex down to 70% of each straight side, the right side first, growing inward.
            let ridges: [SnowPlace] = [Float(1), -1].map { side in
                .ridge(from: SIMD2(0, yTop), control: SIMD2(side * t.halfWidth / 2, (yTop + yB) / 2), to: SIMD2(side * t.halfWidth, yB),
                       reach: 0.7, thickness: 6, inward: SIMD2(-side, 0))
            }
            let tier = FigureLayer(shapes: [.fill(tierPath(i), paint: fill, outline: outline)], snow: ridges)
            guard i < 3 else { return [tier] }
            let s = lightString(i)
            let line = ThemeShape.stroke(ShapeMesh.curve(from: s.from, control: s.control, to: s.to), width: 1.2, paint: stringPaint)
            return [tier, FigureLayer(shapes: [line])]
        }
    }

    /// Tier `i` in units about the tree's base: straight sides from the apex, and a hem of five teeth whose points hang
    /// 7 units below its bottom line.
    private static func tierPath(_ i: Int) -> CGPath {
        let t = tiers[i], yB = -t.bottom
        let hem = (0...10).map { k in SIMD2(t.halfWidth * (1 - Float(k) / 5), k % 2 == 0 ? yB : yB + 7) }
        return ThemeParts.polygon([SIMD2(0, yB - t.height)] + hem)
    }

    /// A six-pointed star about (0, -186), shaded from ice at its heart to frost blue, with a thin navy outline and a
    /// little snow on its top point.
    private static var star: FigureLayer {
        let center = SIMD2<Float>(0, -186)
        let points = (0..<12).map { k in
            let angle = -Float.pi / 2 + Float(k) * Float.pi / 6
            let radius: Float = k % 2 == 0 ? 12 : 6.2
            return center + SIMD2(cos(angle), sin(angle)) * radius
        }
        let shade = Paint.radial(center: center, radius: 12, inner: .rgb(ice), outer: .rgb(frostBlue))
        return FigureLayer(shapes: [.fill(ThemeParts.polygon(points), paint: shade, outline: ThemeOutline(width: 1, color: .rgb(edge)))],
                           snow: [.lump(x: -5, y: -194, width: 10, height: 3, outlined: false)])
    }

    /// 5, 4 and 3 bulbs on the strings of the lower three tiers, each at the point on the string it hangs from.
    private static var lights: [SIMD2<Float>] {
        (0..<3).flatMap { i in ThemeParts.points(5 - i, along: lightString(i)) }
    }

    /// Where the light string of tier `i` hangs: the quadratic's end points and control.
    private static func lightString(_ i: Int) -> (from: SIMD2<Float>, control: SIMD2<Float>, to: SIMD2<Float>) {
        let t = tiers[i]
        let y0 = -t.bottom - 0.3 * t.height - 4
        return (SIMD2(-0.6 * t.halfWidth, y0), SIMD2(0, y0 + 18), SIMD2(0.6 * t.halfWidth, y0))
    }

    // MARK: The snowman

    /// A knitted beanie about the hat pivot: a deep dome with three slate ribs, an ice cuff and pom-pom outlined in
    /// navy, and snow on the dome beside the pom-pom.
    private static var beanie: FigureLayer {
        let dome = CGMutablePath()
        dome.move(to: CGPoint(x: -15, y: -5))
        dome.addLine(to: CGPoint(x: -15, y: -9))
        dome.addQuadCurve(to: CGPoint(x: -6, y: -20), control: CGPoint(x: -15, y: -20))
        dome.addLine(to: CGPoint(x: 6, y: -20))
        dome.addQuadCurve(to: CGPoint(x: 15, y: -9), control: CGPoint(x: 15, y: -20))
        dome.addLine(to: CGPoint(x: 15, y: -5))
        dome.closeSubpath()
        let ribPaint = Paint.solid(.rgb(slate)), outline = ThemeOutline(width: 1, color: .rgb(edge))
        let ribs: [ThemeShape] = [Float(-7.5), 0, 7.5].map { x in
            .stroke([SIMD2(x, -6), SIMD2(x, x == 0 ? -16 : -18.5)], width: 1.2, paint: ribPaint)
        }
        let cuff = ThemeShape.fill(ThemeParts.roundedRect(-16, -6, 32, 7, radius: 3), paint: .solid(.rgb(ice)), outline: outline)
        let pomPom = ThemeShape.fill(ThemeParts.ellipse(SIMD2(0, -21), radii: SIMD2(5, 5), segments: 24), paint: .solid(.rgb(ice)),
                                     outline: outline)
        return FigureLayer(angle: -0.14, shapes: [.fill(dome, paint: .solid(.rgb(deep)))] + ribs + [cuff, pomPom],
                           snow: [.lump(x: 5, y: -19.3, width: 5.5, height: 2.6, outlined: true)])
    }

    /// A snowball of `radius` units about `center`: 32 points, shaded from white at its upper left to pale blue, with a
    /// 1-unit navy outline.
    private static func ball(_ center: SIMD2<Float>, radius: Float) -> ThemeShape {
        let shade = Paint.radial(center: center + SIMD2(-0.35, -0.4) * radius, radius: 1.5 * radius,
                                 inner: .rgb(0xFFFFFF), outer: .rgb(0xBFD9F2))
        return .fill(ThemeParts.ellipse(center, radii: SIMD2(radius, radius), segments: 32), paint: shade,
                     outline: ThemeOutline(width: 1, color: .rgb(edge, alpha: 0.55)))
    }

    // MARK: Bulbs and paths

    /// An icicle about its glass centre, scaled by `scale`, as 18 points: the point 7 units down, then 17 points over the
    /// round top of radius 3.2 centred 2.2 units up, from where one straight side touches it to where the other does.
    private static func icicle(scale: Float) -> CGPath {
        let center = SIMD2<Float>(0, -2.2), radius: Float = 3.2, tip = SIMD2<Float>(0, 7)
        // A side touches the circle where the radius makes this angle with the line from the centre down to the point.
        let side = acos(radius / (tip.y - center.y))
        let top = (0...16).map { k in
            let angle = Float.pi / 2 - side - Float(k) * (2 * Float.pi - 2 * side) / 16
            return center + SIMD2(cos(angle), sin(angle)) * radius
        }
        return ThemeParts.polygon(([tip] + top).map { $0 * scale })
    }

    /// An icicle's highlight, scaled by `scale`: an 8-point ellipse with radii 0.9 × 1.6 at (-1.1, -2.4).
    private static func highlight(scale: Float) -> CGPath {
        ThemeParts.ellipse(SIMD2(-1.1, -2.4) * scale, radii: SIMD2(0.9, 1.6) * scale, segments: 8)
    }

    /// The outline of the rectangle from (x, y), `width` wide and `height` tall, with corners of `radius`, as points
    /// clockwise on screen, each corner a quarter circle through 7 of them.
    private static func roundedRing(_ x: Float, _ y: Float, _ width: Float, _ height: Float, radius: Float) -> [SIMD2<Float>] {
        let centers = [SIMD2(x + width - radius, y + radius), SIMD2(x + width - radius, y + height - radius),
                       SIMD2(x + radius, y + height - radius), SIMD2(x + radius, y + radius)]
        return centers.enumerated().flatMap { corner, c in
            (0...6).map { k in
                let angle = Float(corner - 1) * Float.pi / 2 + Float(k) * Float.pi / 12
                return c + SIMD2(cos(angle), sin(angle)) * radius
            }
        }
    }
}
