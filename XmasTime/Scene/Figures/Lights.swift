import Foundation
import simd

nonisolated enum LightPattern: String, CaseIterable {
    case twinkle
    case wave
    case chase
    case steady
}

nonisolated enum LightPalette: String, CaseIterable {
    case multi
    case warm
    case candy

    private static let multiColors: [SIMD3<Float>] = [
        SIMD3<Float>(255, 77, 77) / 255, SIMD3<Float>(255, 205, 80) / 255, SIMD3<Float>(70, 215, 125) / 255,
        SIMD3<Float>(80, 165, 255) / 255, SIMD3<Float>(255, 120, 210) / 255
    ]
    private static let warmColors: [SIMD3<Float>] = [SIMD3<Float>(255, 214, 150) / 255]
    private static let candyColors: [SIMD3<Float>] = [SIMD3<Float>(255, 70, 70) / 255, SIMD3<Float>(255, 250, 245) / 255]

    var colors: [SIMD3<Float>] {
        switch self {
        case .multi: Self.multiColors
        case .warm: Self.warmColors
        case .candy: Self.candyColors
        }
    }
}

nonisolated struct LightSettings: Equatable {
    var pattern: LightPattern = .twinkle
    var palette: LightPalette = .multi
    /// 0...1; brightness b becomes 1 - (1 - b) * (1 - boost), so a boost of 1 gives exactly 1.
    var boost: Float = 0

    /// Always within 0.1...1.
    func brightness(index: Int, time: Double) -> Float {
        let i = Double(index), t = time
        let value: Double
        switch pattern {
        case .twinkle:
            let speed = 1.3 + Double(((index * 37) % 10 + 10) % 10) / 7
            let n = sin(t * speed + i * 2.4) * sin(t * 0.7 + i * 1.3)
            value = 0.3 + 0.7 * min(max(0.5 + 0.9 * n, 0), 1)
        case .wave:
            value = 0.2 + 0.8 * (0.5 + 0.5 * sin(t * 3.2 - i * 0.55))
        case .chase:
            let raw = i - t * 7
            let p = raw - 5 * (raw / 5).rounded(.down)
            value = p < 1 ? 1 : (p < 2 ? 0.5 : 0.14)
        case .steady:
            value = 0.92 + 0.08 * sin(t * 2 + i)
        }
        let result = Float(min(max(value, 0.1), 1))
        let base = result.isFinite ? result : 0.1
        guard boost > 0 else { return base }
        return 1 - (1 - base) * (1 - min(boost, 1))
    }

    /// Palette colour number `index`, wrapping around.
    func color(index: Int) -> SIMD3<Float> {
        let colors = palette.colors
        return colors[((index % colors.count) + colors.count) % colors.count]
    }
}
