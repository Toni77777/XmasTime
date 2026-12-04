import Foundation

nonisolated enum Wind {
    /// 1 + 1.2 * pow(max(0, sin(0.11 * t + 0.9)), 8)
    static func gust(at time: Double) -> Float {
        Float(gustValue(at: time))
    }

    /// Points per second, positive blows right.
    static func speed(at time: Double, scale: Float) -> Float {
        let t = time
        let base = 26 * sin(0.21 * t) + 14 * sin(0.63 * t + 1.7) + 6 * sin(1.9 * t)
        return Float(base * gustValue(at: t) * Double(scale))
    }

    private static func gustValue(at t: Double) -> Double {
        1 + 1.2 * pow(max(0, sin(0.11 * t + 0.9)), 8)
    }
}
