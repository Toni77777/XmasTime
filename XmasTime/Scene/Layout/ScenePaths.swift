import CoreGraphics
import Foundation
import simd

/// Helpers shared by figures that are drawn in a turned frame of their own.
nonisolated enum ScenePaths {
    /// Colour of the thin bluish outline around white shapes.
    static let snowOutline = SIMD4<Float>.rgb(0x7D98C3, alpha: 0.45)

    /// Parts are built in local coordinates, turned by `angle`, then moved to `origin`.
    static func frame(origin: SIMD2<Float>, angle: Float) -> CGAffineTransform {
        CGAffineTransform(translationX: CGFloat(origin.x), y: CGFloat(origin.y)).rotated(by: CGFloat(angle))
    }

    static func roundedRect(_ x: Float, _ y: Float, _ w: Float, _ h: Float, radius: Float,
                            in frame: CGAffineTransform) -> CGPath {
        let rect = CGRect(x: CGFloat(x), y: CGFloat(y), width: CGFloat(w), height: CGFloat(h))
        var transform = frame
        return CGPath(roundedRect: rect, cornerWidth: CGFloat(radius), cornerHeight: CGFloat(radius),
                      transform: &transform)
    }

    static func closedStroke(_ ring: [SIMD2<Float>], width: Float, color: SIMD4<Float>, into vertices: inout [ShapeVertex]) {
        ShapeMesh.stroke(ring, width: width, paint: .solid(color), closed: true, into: &vertices)
    }

    /// Appends a white snow lump placed in `frame`, filled and outlined in `color`; nothing when there is no lump or it
    /// cannot be placed.
    static func snowLump(x: Float, y: Float, width: Float, height: Float, outlineWidth: Float,
                         color: SIMD4<Float> = snowOutline, in frame: CGAffineTransform, into vertices: inout [ShapeVertex]) {
        guard let lump = SnowCap.lump(x: x, y: y, width: width, height: height),
              let placed = lump.copy(using: [frame]) else { return }
        for ring in ShapeMesh.polygons(from: placed, flatness: 0.2) {
            ShapeMesh.fill(ring, paint: .solid(.rgb(0xFFFFFF)), into: &vertices)
            closedStroke(ring, width: outlineWidth, color: color, into: &vertices)
        }
    }
}
