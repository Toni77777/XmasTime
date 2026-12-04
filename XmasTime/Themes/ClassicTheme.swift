import CoreGraphics
import Foundation
import simd

/// The original look: a scalloped green tree with three light strings and a gold star, a wooden sign, red, teal and
/// violet gifts with gold and white ribbons, a snowman in a top hat and a red scarf, and round bulbs.
nonisolated enum ClassicTheme: SceneTheme {
    /// From the ground up: the bottom of each tier above the base, its height, its half-width.
    static var tiers: [(bottom: Float, height: Float, halfWidth: Float)] {
        [(22, 70, 76), (62, 64, 61), (100, 56, 46), (134, 48, 31)]
    }

    static var flakes: FlakeLook { FlakeLook() }

    static var colors: ThemeColors {
        ThemeColors(snowOutline: .rgb(0x7D98C3, alpha: 0.45), ornamentCap: .rgb(0xC9A23F),
                    signText: .rgb(0xFFF6E6), signShadow: .rgb(0x46280A, alpha: 0.6),
                    wire: .rgb(0x2C4A3A), darkWire: .rgb(0x16301F), halo: SIMD3(0xFF, 0xE1, 0x78) / 255,
                    scarf: .rgb(0xD7263D), face: .rgb(0x20232B), nose: .rgb(0xFF8C2E))
    }

    static var tree: TreeFigure {
        TreeFigure(body: ThemeFigure(layers: [trunk] + tierLayers + [star]), lights: lights,
                   ornaments: Ornaments.places(tiers: tiers, colors: [0xE63946, 0xF4C430, 0x3FA7F5, 0xF08CD8, 0xF2F4F8, 0xFF9F43]))
    }

    static var sign: SignFigure {
        let edge: UInt32 = 0x6E4520
        let board = ThemeParts.roundedRect(-57, -24, 114, 48, radius: 6)
        let wood = Paint.linear(from: SIMD2(0, -24), to: SIMD2(0, 24), start: .rgb(0xC9935A), end: .rgb(0x9A6634))
        let grain = Paint.solid(.rgb(edge, alpha: 0.35))
        return SignFigure(tilt: -0.035,
                          stake: [.fill(ThemeParts.rectangle(-3.5, 0, 7, 74), paint: .solid(.rgb(0x7A4F28)))],
                          board: [.fill(board, paint: wood, outline: ThemeOutline(width: 1.5, color: .rgb(edge))),
                                  .stroke([SIMD2(-49, -6), SIMD2(35, -7)], width: 1, paint: grain),
                                  .stroke([SIMD2(-37, 9), SIMD2(49, 8)], width: 1, paint: grain)],
                          boardSnow: [.lump(x: -54, y: -23, width: 108, height: 7, outlined: true)])
    }

    static var gifts: [GiftFigure] {
        let boxes: [(left: Float, width: Float, height: Float, box: UInt32, ribbon: UInt32)] =
            [(-50, 27, 20, 0xD7263D, 0xFFD166), (33, 22, 25, 0x2A9D8F, 0xFFFFFF), (-14, 19, 15, 0x5E60CE, 0xFFD166)]
        return boxes.map { g in
            let figure = ThemeParts.wrappedGift(width: g.width, height: g.height, box: .solid(.rgb(g.box)), ribbon: .solid(.rgb(g.ribbon)))
            return GiftFigure(left: g.left, width: g.width, figure: figure)
        }
    }

    /// Three shaded snowballs with coal buttons, a red band round the neck, a black top hat with a red band, and stick
    /// arms 30 and 26 units long.
    static var snowman: SnowmanFigure {
        let body = Snowman.body(foot: .zero, unit: 1), r = body.radii
        let red = Paint.solid(.rgb(0xD7263D)), black = Paint.solid(.rgb(0x22262E))
        let buttons: [ThemeShape] = (0..<3).map { k in
            let center = SIMD2(0, body.middle.y - 0.45 * r.y + Float(k) * 0.45 * r.y)
            return .fill(ThemeParts.ellipse(center, radii: SIMD2(2.1, 2.1), segments: 16), paint: .solid(.rgb(0x2B2F38)))
        }
        let neck = body.head.y + 0.8 * r.z
        let band = ThemeShape.stroke(ShapeMesh.curve(from: SIMD2(-0.86 * r.z, neck - 3), control: SIMD2(0, neck + 6),
                                                     to: SIMD2(0.86 * r.z, neck - 3)),
                                     width: 7.5, paint: .solid(colors.scarf))
        // The brim, the crown and the band, with snow on the crown and on both ends of the brim.
        let hat = FigureLayer(angle: -0.14,
                              shapes: [.fill(ThemeParts.roundedRect(-18, -3, 36, 5, radius: 2), paint: black),
                                       .fill(ThemeParts.roundedRect(-11.5, -23, 23, 21, radius: 2.5), paint: black),
                                       .fill(ThemeParts.rectangle(-11.5, -8.5, 23, 4.6), paint: red)],
                              snow: [.lump(x: -10.5, y: -22.5, width: 21, height: 5, outlined: true),
                                     .lump(x: -17, y: -2.5, width: 6, height: 2.4, outlined: true),
                                     .lump(x: 11, y: -2.5, width: 6, height: 2.4, outlined: true)])
        let front = [ball(body.middle, radius: r.y)] + buttons + [ball(body.head, radius: r.z)]
        return SnowmanFigure(back: ThemeFigure(layers: [FigureLayer(shapes: [ball(body.bottom, radius: r.x)])]),
                             front: ThemeFigure(layers: [FigureLayer(shapes: front)]),
                             scarf: ThemeFigure(layers: [FigureLayer(shapes: [band])]),
                             hat: hat, leftArm: ThemeParts.stickArm(length: 30, color: .rgb(0x6B4423)),
                             rightArm: ThemeParts.stickArm(length: 26, color: .rgb(0x6B4423)))
    }

    /// Round glass, 3.6 × 4.8 units on the garland and 2.5 × 3.1 on the tree.
    static var bulb: BulbFigure {
        let garland = SIMD2<Float>(3.6, 4.8), tree = SIMD2<Float>(2.5, 3.1)
        return BulbFigure(glass: ThemeParts.ellipse(.zero, radii: garland, segments: 16), highlight: highlight(of: garland),
                          treeGlass: ThemeParts.ellipse(.zero, radii: tree, segments: 16), treeHighlight: highlight(of: tree),
                          drop: 7.4, treeDrop: 2)
    }

    /// Tier `i` with its scalloped hem, in units about the tree's base.
    static func tierPath(_ i: Int) -> CGPath {
        let t = tiers[i]
        let w = CGFloat(t.halfWidth)
        let yB = CGFloat(-t.bottom), yTop = CGFloat(-(t.bottom + t.height))
        let drop: CGFloat = 8, lift: CGFloat = 2.5
        let controlY = yTop + 0.55 * (yB - yTop)

        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: yTop))
        path.addQuadCurve(to: CGPoint(x: w, y: yB), control: CGPoint(x: 0.35 * w, y: controlY))
        (0..<4).forEach { k in
            let x0 = w - CGFloat(k) * w / 2
            let x1 = x0 - w / 2
            path.addQuadCurve(to: CGPoint(x: x1, y: k == 3 ? yB : yB - lift), control: CGPoint(x: (x0 + x1) / 2, y: yB + drop))
        }
        path.addQuadCurve(to: CGPoint(x: 0, y: yTop), control: CGPoint(x: -0.35 * w, y: controlY))
        path.closeSubpath()
        return path
    }

    private static var trunk: FigureLayer {
        FigureLayer(shapes: [.fill(ThemeParts.rectangle(-8, -30, 16, 30), paint: .solid(.rgb(0x6B4423)))])
    }

    /// Each tier with the snow along its slopes, and after each of the lower three its light string.
    private static var tierLayers: [FigureLayer] {
        let stringPaint = Paint.solid(.rgb(0x0A2819, alpha: 0.9))
        return tiers.enumerated().flatMap { i, t in
            let yB = -t.bottom, yTop = -(t.bottom + t.height)
            let fill = Paint.linear(from: SIMD2(0, yTop), to: SIMD2(0, yB + 8), start: .rgb(0x34A06A), end: .rgb(0x0D4A30))
            // From the apex down to 70% of each side, the right side first, growing inward.
            let ridges: [SnowPlace] = [Float(1), -1].map { side in
                .ridge(from: SIMD2(0, yTop), control: SIMD2(side * 0.35 * t.halfWidth, yTop + 0.55 * (yB - yTop)),
                       to: SIMD2(side * t.halfWidth, yB), reach: 0.7, thickness: 7.5, inward: SIMD2(-side, 0))
            }
            let tier = FigureLayer(shapes: [.fill(tierPath(i), paint: fill)], snow: ridges)
            guard i < 3 else { return [tier] }
            let s = lightString(i)
            let line = ThemeShape.stroke(ShapeMesh.curve(from: s.from, control: s.control, to: s.to), width: 1.2, paint: stringPaint)
            return [tier, FigureLayer(shapes: [line])]
        }
    }

    /// A five-pointed star about (0, -186) with a thin darker outline, and a little snow on its top point.
    private static var star: FigureLayer {
        let points = (0..<10).map { k in
            let angle = -Float.pi / 2 + Float(k) * Float.pi / 5
            let radius: Float = k % 2 == 0 ? 12 : 5.2
            return SIMD2<Float>(0, -186) + SIMD2(cos(angle), sin(angle)) * radius
        }
        let outline = ThemeOutline(width: 1, color: .rgb(0xE0A520))
        return FigureLayer(shapes: [.fill(ThemeParts.polygon(points), paint: .solid(.rgb(0xFFD24D)), outline: outline)],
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

    /// A snowball of `radius` units about `center`: 32 points, shaded from white at its upper left to pale blue, with a
    /// 1-unit outline in the snow outline.
    private static func ball(_ center: SIMD2<Float>, radius: Float) -> ThemeShape {
        let shade = Paint.radial(center: center + SIMD2(-0.35, -0.4) * radius, radius: 1.5 * radius,
                                 inner: .rgb(0xFFFFFF), outer: .rgb(0xC6D6EE))
        return .fill(ThemeParts.ellipse(center, radii: SIMD2(radius, radius), segments: 32), paint: shade,
                     outline: ThemeOutline(width: 1, color: colors.snowOutline))
    }

    /// A bulb's highlight: an 8-point ellipse 0.3 of the glass's radii, centred that far up and left of the glass centre.
    private static func highlight(of radii: SIMD2<Float>) -> CGPath {
        ThemeParts.ellipse(-0.3 * radii, radii: 0.3 * radii, segments: 8)
    }
}
