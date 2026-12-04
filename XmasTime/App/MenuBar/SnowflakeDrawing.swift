import CoreGraphics

/// The app icon's snowflake as a solid shape.
enum SnowflakeDrawing {
    /// `radius` is the arm length. The proportions (of the radius) are: arms 56/330 wide with round caps; twigs from
    /// 150/330 (96/330 long) and from 238/330 (76/330 long), 60 degrees from the arm, pointing outward; a filled
    /// hexagon of circumradius 74/330 with corners between the arms. One arm points up.
    static func draw(in context: CGContext, center: CGPoint, radius: CGFloat, color: CGColor) {
        let unit = radius / 330
        let strokes = CGMutablePath()
        let hexagon = CGMutablePath()
        let twigs = [(start: CGFloat(150), length: CGFloat(96)), (start: 238, length: 76)]
        (0..<6).forEach { arm in
            let angle = CGFloat(arm) * .pi / 3
            let direction = CGVector(dx: sin(angle), dy: cos(angle))
            strokes.move(to: center)
            strokes.addLine(to: point(center, direction, radius))
            twigs.forEach { twig in
                let base = point(center, direction, twig.start * unit)
                [CGFloat(-1), 1].forEach { side in
                    let twigAngle = angle + side * .pi / 3
                    strokes.move(to: base)
                    strokes.addLine(to: point(base, CGVector(dx: sin(twigAngle), dy: cos(twigAngle)), twig.length * unit))
                }
            }
            let corner = angle + .pi / 6
            let cornerPoint = point(center, CGVector(dx: sin(corner), dy: cos(corner)), 74 * unit)
            if arm == 0 { hexagon.move(to: cornerPoint) } else { hexagon.addLine(to: cornerPoint) }
        }
        hexagon.closeSubpath()
        context.saveGState()
        context.setStrokeColor(color)
        context.setFillColor(color)
        context.setLineWidth(56 * unit)
        context.setLineCap(.round)
        context.addPath(strokes)
        context.strokePath()
        context.addPath(hexagon)
        context.fillPath()
        context.restoreGState()
    }

    private static func point(_ origin: CGPoint, _ direction: CGVector, _ distance: CGFloat) -> CGPoint {
        CGPoint(x: origin.x + direction.dx * distance, y: origin.y + direction.dy * distance)
    }
}
