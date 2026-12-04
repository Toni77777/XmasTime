import simd

/// How one line of text looks.
nonisolated struct TextStyle: Hashable {
    /// Points.
    var size: Float
    /// Core Text weight trait: 0.3 semibold, 0.4 bold, 0.56 heavy.
    var weight: Float
    /// Straight sRGB.
    var color: SIMD4<Float>
}

nonisolated struct TextLine: Hashable {
    var text: String
    var style: TextStyle
    /// The middle of the line, points from the top of the box.
    var centerY: Float
}

nonisolated struct TextShadow: Hashable {
    /// Straight sRGB.
    var color: SIMD4<Float>
    /// Points, downward.
    var offsetY: Float
}

nonisolated struct TextContent: Hashable {
    /// The box, points.
    var size: SIMD2<Float>
    var lines: [TextLine]
    var shadow: TextShadow?
}

/// A text box placed on the screen.
nonisolated struct TextLabel: Equatable {
    var content: TextContent
    var center: SIMD2<Float>
    /// Radians, positive turns toward positive y.
    var angle: Float
    var opacity: Float

    /// Top-left, top-right, bottom-right, bottom-left of the box, turned around `center`.
    var corners: [SIMD2<Float>] {
        let p = cornerPoints
        return [p.0, p.1, p.2, p.3]
    }

    /// The same corners without an array, for the frame path.
    var cornerPoints: (SIMD2<Float>, SIMD2<Float>, SIMD2<Float>, SIMD2<Float>) {
        let h = content.size / 2
        let c = cos(angle), s = sin(angle)
        func corner(_ x: Float, _ y: Float) -> SIMD2<Float> {
            center + SIMD2(x * c - y * s, x * s + y * c)
        }
        return (corner(-h.x, -h.y), corner(h.x, -h.y), corner(h.x, h.y), corner(-h.x, h.y))
    }
}

nonisolated extension TextLabel {
    /// The label placed as its mirror image about x = width / 2: the centre's x flipped and the turn reversed, the text
    /// itself still reading forward.
    func mirrored(width: Float) -> TextLabel {
        var label = self
        label.center.x = width - center.x
        label.angle = -angle
        return label
    }
}
