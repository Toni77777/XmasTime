import Foundation
import simd

/// The scene's state that moves over time: garland lifts, the snowman's gaze, snow caps and waves.
nonisolated struct SceneState: Equatable {
    static let liftRate: Float = 9
    static let lookRate: Float = 7
    static let restingLook = SIMD2<Float>(-2.5, 0)
    /// Six half-swings of the arm, so a wave ends where it began.
    static let waveDuration: Double = 2 * Double.pi / 3

    /// One per garland segment, 0...1.
    private(set) var lifts: [Float] = []
    /// The snowman's face offset, in units.
    private(set) var look: SIMD2<Float> = SceneState.restingLook
    /// 0...1
    private(set) var capAmount: Float = 0
    private(set) var waveStart: Double?
    private(set) var nextWave: Double
    private var random: SeededRandom

    init(seed: UInt64, time: Double = 0) {
        var random = SeededRandom(seed: seed)
        nextWave = time + Self.pause(using: &random)
        self.random = random
    }

    mutating func advance(dt: Float, time: Double, intensity: Float, liftTargets: [Float], lookTarget: SIMD2<Float>?) {
        guard dt > 0 else { return }
        if lifts.count != liftTargets.count {
            lifts = (0..<liftTargets.count).map { $0 < lifts.count ? lifts[$0] : 0 }
        }
        let liftStep = min(1, Self.liftRate * dt)
        for i in lifts.indices {
            lifts[i] += (liftTargets[i] - lifts[i]) * liftStep
        }
        let lookStep = min(1, Self.lookRate * dt)
        look += ((lookTarget ?? Self.restingLook) - look) * lookStep
        capAmount = min(1, capAmount + (0.0006 + 0.0028 * intensity) * dt)

        if waveStart == nil, time >= nextWave {
            waveStart = time
        }
        if let start = waveStart, time - start >= Self.waveDuration {
            waveStart = nil
            nextWave = time + Self.pause(using: &random)
        }
    }

    /// Melts the caps while the snow is off and, for any time off, lowers every lift and rests the gaze.
    mutating func settle(seconds: Float) {
        capAmount = max(0, capAmount - 0.0008 * seconds)
        guard seconds > 0 else { return }
        lifts = Array(repeating: 0, count: lifts.count)
        look = Self.restingLook
    }

    func isWaving(at time: Double) -> Bool {
        guard let start = waveStart else { return false }
        return time - start < Self.waveDuration
    }

    /// Where the snowman looks for a cursor, or nil to rest.
    static func lookTarget(cursor: SIMD2<Float>?, head: SIMD2<Float>, unit: Float) -> SIMD2<Float>? {
        guard let cursor, unit > 0 else { return nil }
        let offset = cursor - head
        let distance = simd_length(offset)
        guard distance.isFinite else { return nil }
        guard distance > 0 else { return .zero }
        let strength = min(1, distance / (220 * unit))
        return offset / distance * strength * SIMD2<Float>(5, 3.4)
    }

    private static func pause(using random: inout SeededRandom) -> Double {
        Double.random(in: 30...60, using: &random)
    }
}
