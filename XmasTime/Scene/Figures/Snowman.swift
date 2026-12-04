import Foundation
import simd

/// What the snowman is doing at one instant.
nonisolated struct SnowmanPose: Equatable {
    /// Face offset in units.
    var look: SIMD2<Float>
    /// Radians added to the left arm.
    var waveAngle: Float
    var blink: Bool
    /// -1...1
    var windLean: Float
}

nonisolated struct SnowmanBody: Equatable {
    /// Where it stands.
    var foot: SIMD2<Float>
    /// Ball centres.
    var bottom: SIMD2<Float>, middle: SIMD2<Float>, head: SIMD2<Float>
    /// Ball radii, points.
    var radii: SIMD3<Float>
}

/// The snowman: the skeleton the theme's figures are drawn around, and the parts it moves each frame: the arms, the
/// scarf's flying end, the face and the hat. Points, origin top-left, y grows downward; angles run from the positive x
/// axis toward positive y.
nonisolated enum Snowman {
    static func pose(state: SceneState, time: Double, wind: Float) -> SnowmanPose {
        let waving = state.isWaving(at: time)
        let start = state.waveStart ?? time
        return SnowmanPose(look: state.look,
                           waveAngle: waving ? Float(sin((time - start) * 9)) * 0.38 : 0,
                           blink: time.truncatingRemainder(dividingBy: 4.2) < 0.14,
                           windLean: min(1, max(-1, wind / 40)))
    }

    static func body(layout: SceneLayout, drift: Drift) -> SnowmanBody {
        let x = layout.snowmanX
        return body(foot: SIMD2(x, layout.ground(at: x, drift: drift) + 6 * layout.unit), unit: layout.unit)
    }

    /// The skeleton standing at `foot`, `unit` points per unit. At the origin with a unit of 1 it is in units about
    /// the foot, which is how a theme reads it.
    static func body(foot: SIMD2<Float>, unit u: Float) -> SnowmanBody {
        let r1 = 33 * u, r2 = 24 * u, r3 = 17 * u
        let bottomY = foot.y - 0.82 * r1
        let middleY = bottomY - 0.72 * r1 - 0.62 * r2
        let headY = middleY - 0.7 * r2 - 0.62 * r3
        return SnowmanBody(foot: foot, bottom: SIMD2(foot.x, bottomY), middle: SIMD2(foot.x, middleY),
                           head: SIMD2(foot.x, headY), radii: SIMD3(r1, r2, r3))
    }

    static func leftArmAngle(pose: SnowmanPose, time: Double) -> Float {
        pose.waveAngle != 0 ? -2.55 + pose.waveAngle : -2.55 + 0.04 * Float(sin(0.8 * time))
    }

    private static func noseDirection(_ pose: SnowmanPose) -> Float {
        min(1, max(-1, pose.look.x / 2.2))
    }

    static func nose(body: SnowmanBody, pose: SnowmanPose, unit u: Float) -> [SIMD2<Float>] {
        let nd = noseDirection(pose)
        let n = SIMD2(body.head.x + pose.look.x * u, body.head.y + pose.look.y * u + 1.5 * u)
        return [SIMD2(n.x, n.y - 3 * u),
                SIMD2(n.x + 15 * u * nd, n.y + 2 * u + 0.6 * u * pose.look.y),
                SIMD2(n.x, n.y + 3 * u)]
    }

    static func scarfTail(body: SnowmanBody, pose: SnowmanPose, time: Double, unit u: Float)
        -> (from: SIMD2<Float>, control: SIMD2<Float>, to: SIMD2<Float>) {
        let lean = pose.windLean
        let yN = body.head.y + 0.8 * body.radii.z
        let s = SIMD2(body.foot.x - 0.45 * body.radii.z, yN + 3 * u)
        return (s,
                SIMD2(s.x + 4 * u * lean, s.y + 14 * u),
                SIMD2(s.x + 17 * u * lean + 1.8 * u * Float(sin(5 * time)), s.y + (25 - 9 * abs(lean)) * u))
    }

    // MARK: Drawing helpers

    private static func solid(_ hex: UInt32, alpha: Float = 1) -> Paint { .solid(.rgb(hex, alpha: alpha)) }

    private static func disc(_ center: SIMD2<Float>, _ radius: Float, _ paint: Paint, into out: inout [ShapeVertex]) {
        ShapeMesh.fill(ShapeMesh.ellipse(center: center, radii: SIMD2(radius, radius), segments: 16), paint: paint, into: &out)
    }

    /// Appends an arm's pieces turned by `angle`, scaled by `unit` and moved to `shoulder`, each stroked `width * unit` wide.
    private static func appendArm(_ pieces: [StrokePiece], shoulder: SIMD2<Float>, angle: Float, unit u: Float,
                                  into out: inout [ShapeVertex]) {
        let c = cos(angle) * u, s = sin(angle) * u
        for piece in pieces {
            var points: [SIMD2<Float>] = []
            points.reserveCapacity(piece.points.count)
            for p in piece.points {
                points.append(shoulder + SIMD2(p.x * c - p.y * s, p.x * s + p.y * c))
            }
            ShapeMesh.stroke(points, width: piece.width * u, paint: .solid(piece.color), into: &out)
        }
    }

    /// Appends the eyes, open or shut, the mouth and the nose, turned toward `pose.look`.
    private static func appendFace(body b: SnowmanBody, pose: SnowmanPose, unit u: Float, colors: ThemeColors,
                                   into out: inout [ShapeVertex]) {
        let ox = pose.look.x * u, oy = pose.look.y * u
        let dark = Paint.solid(colors.face)
        for side: Float in [-1, 1] {
            let eye = SIMD2(b.head.x + 1.2 * ox + side * 6 * u, b.head.y + oy - 4 * u)
            if pose.blink {
                ShapeMesh.stroke([eye - SIMD2(2.4 * u, 0), eye + SIMD2(2.4 * u, 0)], width: 1.6 * u, paint: dark, into: &out)
            } else {
                disc(eye, 2.5 * u, dark, into: &out)
                disc(eye + SIMD2(-0.8 * u + 0.12 * ox, -0.8 * u), 0.8 * u, solid(0xFFFFFF, alpha: 0.85), into: &out)
            }
        }
        for k in -2...2 {
            let f = Float(k)
            disc(SIMD2(b.head.x + 1.1 * ox + 3.2 * u * f, b.head.y + oy + 9 * u - 0.9 * u * f * f), 1.15 * u, dark, into: &out)
        }

        let orange = Paint.solid(colors.nose)
        ShapeMesh.fill(nose(body: b, pose: pose, unit: u), paint: orange, into: &out)
        if abs(noseDirection(pose)) < 0.5 {
            disc(SIMD2(b.head.x + ox, b.head.y + oy + 1.5 * u), 3 * u, orange, into: &out)
        }
    }

    static func shapes(layout: SceneLayout, drift: Drift, pose: SnowmanPose, time: Double, capAmount: Float,
                       meshes: ThemeMeshes) -> [ShapeVertex] {
        var out: [ShapeVertex] = []
        append(layout: layout, drift: drift, pose: pose, time: time, capAmount: capAmount, meshes: meshes, into: &out)
        return out
    }

    /// Appends what `shapes(layout:drift:pose:time:capAmount:meshes:)` returns: the theme's back figure, the arms, the
    /// front figure, the scarf's flying end, the scarf figure, the face, and the hat with its snow.
    static func append(layout: SceneLayout, drift: Drift, pose: SnowmanPose, time: Double, capAmount: Float,
                       meshes: ThemeMeshes, into out: inout [ShapeVertex]) {
        let u = layout.unit
        guard u > 0 else { return }
        let b = body(layout: layout, drift: drift)
        let x = b.foot.x
        let r2 = b.radii.y, r3 = b.radii.z
        let ox = pose.look.x * u
        let figures = meshes.snowman, colors = meshes.colors

        figures.back.append(at: b.foot, capAmount: capAmount, snowOutline: colors.snowOutline, into: &out)
        appendArm(figures.leftArm, shoulder: SIMD2(x - 0.8 * r2, b.middle.y - 2 * u), angle: leftArmAngle(pose: pose, time: time),
                  unit: u, into: &out)
        appendArm(figures.rightArm, shoulder: SIMD2(x + 0.8 * r2, b.middle.y), angle: -0.5 + 0.04 * Float(sin(0.7 * time)),
                  unit: u, into: &out)
        figures.front.append(at: b.foot, capAmount: capAmount, snowOutline: colors.snowOutline, into: &out)

        let tail = scarfTail(body: b, pose: pose, time: time, unit: u)
        ShapeMesh.stroke(ShapeMesh.curve(from: tail.from, control: tail.control, to: tail.to),
                         width: 6.5 * u, paint: .solid(colors.scarf), into: &out)
        figures.scarf.append(at: b.foot, capAmount: capAmount, snowOutline: colors.snowOutline, into: &out)

        appendFace(body: b, pose: pose, unit: u, colors: colors, into: &out)
        figures.hat.append(at: SIMD2(b.head.x + 0.25 * ox, b.head.y - 0.8 * r3), capAmount: capAmount,
                           snowOutline: colors.snowOutline, into: &out)
    }
}
