import CoreGraphics
import Foundation
import simd

/// The snowman's speech bubble, shown once at the first launch.
/// Points, origin top-left, y grows downward.
nonisolated enum Bubble {
    /// Seconds from appearing to gone.
    static let duration: Double = 9
    private static let size = SIMD2<Float>(164, 60)
    private static let lineSpacing: Float = 15

    /// Fades in and out over 0.4 s at both ends; 0 outside the bubble's time.
    static func opacity(age: Double) -> Float {
        guard age > 0, age < duration else { return 0 }
        return Float(min(max(min(age, duration - age) * 2.5, 0), 1))
    }

    private static func boxOrigin(layout: SceneLayout, head: SIMD2<Float>) -> SIMD2<Float> {
        SIMD2(layout.size.x - 170 * layout.unit, head.y - 129 * layout.unit)
    }

    /// The middle of the box, where the text sits.
    static func center(layout: SceneLayout, head: SIMD2<Float>) -> SIMD2<Float> {
        boxOrigin(layout: layout, head: head) + size * layout.unit / 2
    }

    static func frame(layout: SceneLayout, head: SIMD2<Float>)
        -> (origin: SIMD2<Float>, size: SIMD2<Float>, tail: [SIMD2<Float>]) {
        let u = layout.unit
        let origin = boxOrigin(layout: layout, head: head)
        let bottom = origin.y + size.y * u
        let x = layout.snowmanX
        let tail = [SIMD2(x - 4 * u, bottom - u), SIMD2(x + 6 * u, bottom + 18 * u), SIMD2(x + 16 * u, bottom - u)]
        return (origin, size * u, tail)
    }

    static func append(layout: SceneLayout, head: SIMD2<Float>, opacity: Float, into out: inout [ShapeVertex]) {
        guard layout.unit > 0, opacity > 0 else { return }
        let u = layout.unit
        let box = frame(layout: layout, head: head)
        let white = Paint.solid(.rgb(0xFFFFFF, alpha: 0.96 * opacity))
        let rect = ScenePaths.roundedRect(box.origin.x, box.origin.y, box.size.x, box.size.y, radius: 12 * u,
                                          in: .identity)
        for ring in ShapeMesh.polygons(from: rect) { ShapeMesh.fill(ring, paint: white, into: &out) }
        ShapeMesh.fill(box.tail, paint: white, into: &out)
        var outline = ScenePaths.snowOutline
        outline.w *= opacity
        for ring in ShapeMesh.polygons(from: edge(origin: box.origin, size: box.size, tail: box.tail, radius: 12 * u)) {
            ScenePaths.closedStroke(ring, width: u, color: outline, into: &out)
        }
    }

    /// The edge round the box and the tail as one ring: the box's bottom side is open where the tail meets it and
    /// the tail's two outer sides close it, so no edge crosses the tail's root.
    private static func edge(origin: SIMD2<Float>, size: SIMD2<Float>, tail: [SIMD2<Float>], radius: Float) -> CGPath {
        let left = CGFloat(origin.x), top = CGFloat(origin.y)
        let right = CGFloat(origin.x + size.x), bottom = CGFloat(origin.y + size.y)
        let tip = tail[1]
        // Where a side of the tail, from its root inside the box to the tip, crosses the box's bottom side.
        func crossing(_ root: SIMD2<Float>) -> CGPoint {
            let k = (origin.y + size.y - root.y) / (tip.y - root.y)
            return CGPoint(x: CGFloat(root.x + (tip.x - root.x) * k), y: bottom)
        }
        let r = CGFloat(radius)
        let path = CGMutablePath()
        path.move(to: crossing(tail[0]))
        path.addLine(to: CGPoint(x: CGFloat(tip.x), y: CGFloat(tip.y)))
        path.addLine(to: crossing(tail[2]))
        path.addArc(tangent1End: CGPoint(x: right, y: bottom), tangent2End: CGPoint(x: right, y: top), radius: r)
        path.addArc(tangent1End: CGPoint(x: right, y: top), tangent2End: CGPoint(x: left, y: top), radius: r)
        path.addArc(tangent1End: CGPoint(x: left, y: top), tangent2End: CGPoint(x: left, y: bottom), radius: r)
        path.addArc(tangent1End: CGPoint(x: left, y: bottom), tangent2End: CGPoint(x: right, y: bottom), radius: r)
        path.closeSubpath()
        return path
    }

    static func label(layout: SceneLayout, head: SIMD2<Float>, lines: [String], opacity: Float) -> TextLabel {
        let u = layout.unit
        let style = TextStyle(size: 11.5 * u, weight: 0.3, color: .rgb(0x1C2430))
        var content: [TextLine] = []
        content.reserveCapacity(lines.count)
        for (i, text) in lines.enumerated() {
            let centerY = (size.y / 2 + (Float(i) - Float(lines.count - 1) / 2) * lineSpacing) * u
            content.append(TextLine(text: text, style: style, centerY: centerY))
        }
        return TextLabel(content: TextContent(size: SIMD2(150, 60) * u, lines: content, shadow: nil),
                         center: center(layout: layout, head: head), angle: 0, opacity: opacity)
    }
}
