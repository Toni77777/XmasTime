import Foundation
import simd

/// The burst of light round the tree's star at Christmas midnight.
nonisolated enum StarFlare {
    static let duration: Double = 3.5

    /// 0 to 1 and back over `duration`; 0 outside it.
    static func envelope(age: Double) -> Float {
        guard age >= 0, age <= duration else { return 0 }
        return Float(pow(max(0, sin(Double.pi * age / duration)), 0.6))
    }

    /// Two soft glows and twelve turning rays round `center`; nothing when the envelope is 0.
    static func append(center: SIMD2<Float>, unit: Float, age: Double, into glow: inout [ShapeVertex]) {
        let e = envelope(age: age)
        guard e > 0, unit > 0 else { return }
        let radius = (50 + 150 * e) * unit
        ShapeMesh.fan(center: center, radius: radius, segments: 24,
                      paint: .radial(center: center, radius: radius,
                                     inner: .rgb(0xFFE18C, alpha: 0.6 * e), outer: .rgb(0xFFE18C, alpha: 0)),
                      into: &glow)
        let core = 0.3 * radius
        ShapeMesh.fan(center: center, radius: core, segments: 16,
                      paint: .radial(center: center, radius: core,
                                     inner: .rgb(0xFFF5C8, alpha: 0.8 * e), outer: .rgb(0xFFF5C8, alpha: 0)),
                      into: &glow)
        let paint = Paint.solid(.rgb(0xFFEBAA, alpha: 0.7 * e))
        for k in 0..<12 {
            let angle = Float(k) * Float.pi / 6 + 0.5 * Float(age)
            let direction = SIMD2<Float>(cos(angle), sin(angle))
            let reach = 40 + (k % 2 == 1 ? 60 : 110) * e
            ShapeMesh.stroke([center + direction * (16 * unit), center + direction * (reach * unit)],
                             width: 2 * unit, paint: paint, into: &glow)
        }
    }
}
