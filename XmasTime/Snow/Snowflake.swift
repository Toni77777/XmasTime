import Foundation
import simd

nonisolated struct Snowflake: Equatable {
    /// Points: flakes at least this big are crystals.
    static let crystalRadius: Float = 2.6

    /// Points, origin top-left, y down.
    var position: SIMD2<Float>
    /// 0 far ... 1 near.
    var depth: Float
    /// 0.9 + depth * depth * 4.2
    var radius: Float
    /// 20 + depth * 62, points per second.
    var fallSpeed: Float
    /// 0 ..< 2π
    var phase: Float
    /// Radians.
    var rotation: Float
    /// Radians per second, -1...1.
    var spin: Float
    /// Extra velocity from the pointer, points per second.
    var impulse: SIMD2<Float>

    /// The near flakes are drawn as crystals.
    var isCrystal: Bool { radius >= Self.crystalRadius }
}
