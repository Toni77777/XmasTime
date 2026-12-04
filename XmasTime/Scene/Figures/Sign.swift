import Foundation
import simd

/// The sign: the theme's stake and tilted board about the board's centre, and the text on the board.
/// Points, origin top-left, y grows downward.
nonisolated enum Sign {
    /// The foot of the stake sits 5 units below the ground line.
    private static func foot(layout: SceneLayout, drift: Drift) -> Float {
        layout.ground(at: layout.signX, drift: drift) + 5 * layout.unit
    }

    static func boardCenter(layout: SceneLayout, drift: Drift) -> SIMD2<Float> {
        SIMD2(layout.signX, foot(layout: layout, drift: drift) - 74 * layout.unit)
    }

    static func shapes(layout: SceneLayout, drift: Drift, capAmount: Float, meshes: ThemeMeshes) -> [ShapeVertex] {
        var out: [ShapeVertex] = []
        append(layout: layout, drift: drift, capAmount: capAmount, meshes: meshes, into: &out)
        return out
    }

    /// Appends what `shapes(layout:drift:capAmount:meshes:)` returns: the theme's sign and its snow at the board's centre.
    static func append(layout: SceneLayout, drift: Drift, capAmount: Float, meshes: ThemeMeshes, into out: inout [ShapeVertex]) {
        guard layout.unit > 0 else { return }
        meshes.sign.append(at: boardCenter(layout: layout, drift: drift), capAmount: capAmount,
                           snowOutline: meshes.colors.snowOutline, into: &out)
    }

    /// The text on a board whose centre is `center`, turned and coloured as `look` says. A greeting (a message without
    /// a subtitle) takes one line per line of its title, 15 units apart about the board's middle, 22 units down.
    static func label(_ message: SignMessage, center: SIMD2<Float>, layout: SceneLayout, look: SignLook) -> TextLabel {
        let u = layout.unit
        let color = look.text
        let lines: [TextLine]
        if let subtitle = message.subtitle {
            lines = [TextLine(text: message.title, style: TextStyle(size: 21 * u, weight: 0.56, color: color), centerY: 15 * u),
                     TextLine(text: subtitle, style: TextStyle(size: 10.5 * u, weight: 0.3, color: color), centerY: 34 * u)]
        } else {
            let parts = message.title.components(separatedBy: "\n"), style = TextStyle(size: 11.5 * u, weight: 0.4, color: color)
            lines = parts.enumerated().map { i, text in
                TextLine(text: text, style: style, centerY: (22 + (Float(i) - Float(parts.count - 1) / 2) * 15) * u)
            }
        }
        return TextLabel(content: TextContent(size: SIMD2(108, 44) * u, lines: lines,
                                              shadow: TextShadow(color: look.shadow, offsetY: 1.2 * u)),
                         center: center, angle: look.tilt, opacity: 1)
    }
}
