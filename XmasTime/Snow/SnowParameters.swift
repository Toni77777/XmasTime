import Foundation
import simd

nonisolated struct SnowParameters: Equatable {
    /// Screen area the flake budget is tuned for.
    static let referenceArea: Float = 1512 * 982
    /// Upper bound for flakes across all screens.
    static let globalFlakeCap = 2000

    static let light = SnowParameters(intensity: 0.15)
    static let moderate = SnowParameters(intensity: 0.37)
    static let heavy = SnowParameters(intensity: 0.65)
    static let blizzard = SnowParameters(intensity: 1.0)
    /// The snow while Reduce Motion is on, whatever preset is chosen: the light preset's flakes at half speed.
    static let calm = SnowParameters(intensity: 0.15, speed: 0.5)

    /// Clamped to 0...1; NaN becomes 0.
    let intensity: Float
    /// Scales the fall and the wind; 1 for every preset.
    let speed: Float

    init(intensity: Float, speed: Float = 1) {
        self.intensity = intensity.isNaN ? 0 : min(max(intensity, 0), 1)
        self.speed = speed
    }

    /// (0.8 + 0.6 * intensity) * speed
    var fallSpeedScale: Float { (0.8 + 0.6 * intensity) * speed }

    /// (0.6 + intensity) * speed
    var windScale: Float { (0.6 + intensity) * speed }

    /// Flakes for one screen, limited to its share of the global cap.
    /// Zero when either side is below 1, negative, NaN or infinite.
    func flakeCount(for size: SIMD2<Float>, screenCount: Int) -> Int {
        guard size.x.isFinite, size.y.isFinite, size.x >= 1, size.y >= 1 else { return 0 }
        let i = Double(intensity)
        let area = Double(size.x) * Double(size.y)
        let scaled = (40 + i * i * 1160) * area / Double(Self.referenceArea)
        let cap = Self.globalFlakeCap / max(1, screenCount)
        return min(Int(min(scaled, Double(Self.globalFlakeCap)).rounded()), cap)
    }
}
