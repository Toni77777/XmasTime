import Foundation
import simd

/// Where one advent ornament hangs.
nonisolated struct OrnamentPlace: Equatable {
    var center: SIMD2<Float>
    var radius: Float
    var color: UInt32
    var tier: Int
}

/// The 24 ornaments on the tree's tiers, one for each day of the countdown.
nonisolated enum Ornaments {
    static let count = 24
    static let popDuration: Double = 0.6
    private static let perTier = [9, 7, 5, 3]

    /// The places on the four `tiers` (from the ground up: bottom, height and half-width) in the order the ornaments
    /// appear, each in one of `colors`; units with the tree's base at the origin. The same for the same tiers and
    /// colours; none without colours.
    static func places(tiers: [(bottom: Float, height: Float, halfWidth: Float)], colors: [UInt32]) -> [OrnamentPlace] {
        precondition(tiers.count >= perTier.count, "The ornaments hang on \(perTier.count) tiers; the theme gives \(tiers.count).")
        guard !colors.isEmpty else { return [] }
        var s: UInt64 = 7
        func r() -> Float {
            s = s * 16807 % 2147483647
            return Float(Double(s) / 2147483647)
        }
        var keyed: [(key: Float, place: OrnamentPlace)] = []
        keyed.reserveCapacity(count)
        perTier.enumerated().forEach { tier, n in
            let t = tiers[tier]
            (0..<n).forEach { k in
                let fx = ((Float(k) + 0.5) / Float(n) * 2 - 1) * 0.82 + (r() - 0.5) * 0.1
                let fy = 0.1 + 0.2 * Float(k % 3) + (r() - 0.5) * 0.06
                let color = colors[min(Int(r() * Float(colors.count)), colors.count - 1)]
                let key = r()
                let center = SIMD2(fx * t.halfWidth * (1 - fy) * 0.8, -t.bottom - fy * t.height)
                keyed.append((key, OrnamentPlace(center: center, radius: 4.9 - 0.45 * Float(tier), color: color, tier: tier)))
            }
        }
        keyed.sort { $0.key < $1.key }
        return keyed.map(\.place)
    }

    /// Appends the ornaments of `range`, clamped to the 24 there are.
    static func append(base: SIMD2<Float>, unit u: Float, range: Range<Int>, meshes: ThemeMeshes, into out: inout [ShapeVertex]) {
        let low = max(range.lowerBound, 0), high = min(range.upperBound, count)
        guard low < high else { return }
        for i in low..<high {
            appendOne(i, base: base, unit: u, scale: 1, meshes: meshes, into: &out)
        }
    }

    /// One of the theme's ornaments hung on the tree standing at `base`, its ball scaled by `scale` about its centre.
    static func appendOne(_ index: Int, base: SIMD2<Float>, unit u: Float, scale: Float, meshes: ThemeMeshes,
                          into out: inout [ShapeVertex]) {
        guard u > 0, index >= 0, index < meshes.ornaments.count else { return }
        let p = meshes.ornaments[index]
        let center = base + p.center * u
        let x = center.x, y = center.y
        let radius = p.radius * u * scale
        ShapeMesh.fill(ShapeMesh.ellipse(center: SIMD2(x + 0.8 * u, y + 1.2 * u), radii: SIMD2(radius, radius), segments: 16),
                       paint: .solid(.rgb(0x000000, alpha: 0.25)), into: &out)
        ShapeMesh.fill(ShapeMesh.ellipse(center: center, radii: SIMD2(radius, radius), segments: 16),
                       paint: .solid(.rgb(p.color)), into: &out)
        let highlight = 0.28 * radius
        ShapeMesh.fill(ShapeMesh.ellipse(center: SIMD2(x - 0.32 * radius, y - 0.34 * radius),
                                         radii: SIMD2(highlight, highlight), segments: 8),
                       paint: .solid(.rgb(0xFFFFFF, alpha: 0.75)), into: &out)
        let left = x - 1.2 * u, top = y - radius - 1.6 * u
        ShapeMesh.fill([SIMD2(left, top), SIMD2(left + 2.4 * u, top), SIMD2(left + 2.4 * u, top + 2 * u), SIMD2(left, top + 2 * u)],
                       paint: .solid(meshes.colors.ornamentCap), into: &out)
    }

    /// 1 + 0.9 sin(pi age / 0.6) while the newest ornament pops, else 1.
    static func popScale(age: Double) -> Float {
        guard age > 0, age < popDuration else { return 1 }
        return Float(1 + 0.9 * sin(Double.pi * age / popDuration))
    }
}
