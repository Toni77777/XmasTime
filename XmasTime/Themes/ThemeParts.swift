import CoreGraphics
import Foundation
import simd

/// Paths and parts the themes build their figures from, in units; the colours and coordinates stay in each theme.
nonisolated enum ThemeParts {
    /// A closed path through `points`.
    static func polygon(_ points: [SIMD2<Float>]) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: points.map { CGPoint(x: CGFloat($0.x), y: CGFloat($0.y)) })
        path.closeSubpath()
        return path
    }

    /// The rectangle from (x, y), `width` wide and `height` tall, as a closed path from its top-left corner clockwise on screen.
    static func rectangle(_ x: Float, _ y: Float, _ width: Float, _ height: Float) -> CGPath {
        polygon([SIMD2(x, y), SIMD2(x + width, y), SIMD2(x + width, y + height), SIMD2(x, y + height)])
    }

    /// The rectangle from (x, y), `width` wide and `height` tall, with corners of `radius`.
    static func roundedRect(_ x: Float, _ y: Float, _ width: Float, _ height: Float, radius: Float) -> CGPath {
        CGPath(roundedRect: CGRect(x: CGFloat(x), y: CGFloat(y), width: CGFloat(width), height: CGFloat(height)),
               cornerWidth: CGFloat(radius), cornerHeight: CGFloat(radius), transform: nil)
    }

    /// The ellipse about `center` through `segments` points, starting at its right-hand extreme.
    static func ellipse(_ center: SIMD2<Float>, radii: SIMD2<Float>, segments: Int) -> CGPath {
        polygon(ShapeMesh.ellipse(center: center, radii: radii, segments: segments))
    }

    /// `count` points along the quadratic, at the middles of `count` equal steps of its parameter.
    static func points(_ count: Int, along curve: (from: SIMD2<Float>, control: SIMD2<Float>, to: SIMD2<Float>)) -> [SIMD2<Float>] {
        (0..<count).map { k in
            let t = (Float(k) + 0.5) / Float(count), r = 1 - t
            return (r * r) * curve.from + (2 * r * t) * curve.control + (t * t) * curve.to
        }
    }

    /// A stick arm `length` units long along +x in `color`, 2.4 units wide, with two fingers 0.3 of it long, ±0.7 radians
    /// off it at 0.7 of its length.
    static func stickArm(length: Float, color: SIMD4<Float>) -> [StrokePiece] {
        let knuckle = SIMD2<Float>(0.7 * length, 0)
        let fingers = [Float(-1), 1].map { side in
            StrokePiece(points: [knuckle, knuckle + SIMD2(cos(side * 0.7), sin(side * 0.7)) * (0.3 * length)], width: 2.4, color: color)
        }
        return [StrokePiece(points: [.zero, SIMD2(length, 0)], width: 2.4, color: color)] + fingers
    }

    /// A gift `width` × `height` units about its bottom-left corner: a box with corners of 2.5 in `box`, edged by `outline`
    /// when there is one; a ribbon in `ribbon` 4 units wide down its middle and 3.4 wide across it at 0.62 of its height;
    /// a bow of two loops on its lid; and a lump of snow along the lid.
    static func wrappedGift(width w: Float, height h: Float, box: Paint, ribbon: Paint, outline: ThemeOutline? = nil) -> ThemeFigure {
        let shapes: [ThemeShape] = [.fill(roundedRect(0, -h, w, h, radius: 2.5), paint: box, outline: outline),
                                    .fill(rectangle(w / 2 - 2, -h, 4, h), paint: ribbon),
                                    .fill(rectangle(0, -0.62 * h, w, 3.4), paint: ribbon)]
        let bows: [ThemeShape] = [Float(-1), 1].map { side in
            .fill(polygon(bowLoop(center: SIMD2(w / 2 + side * 4, -h - 2.5), angle: side * 0.5)), paint: ribbon)
        }
        let snow = SnowPlace.lump(x: 1, y: -h + 0.5, width: w - 2, height: 3.2, outlined: true)
        return ThemeFigure(layers: [FigureLayer(shapes: shapes + bows, snow: [snow])])
    }

    /// One loop of a bow: a 16-point ellipse 8 × 5.6 units turned by `angle` about `center`.
    private static func bowLoop(center: SIMD2<Float>, angle: Float) -> [SIMD2<Float>] {
        let c = cos(angle), s = sin(angle)
        return ShapeMesh.ellipse(center: .zero, radii: SIMD2(4, 2.8), segments: 16).map { p in
            center + SIMD2(p.x * c - p.y * s, p.x * s + p.y * c)
        }
    }
}
