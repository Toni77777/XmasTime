import Foundation
import simd

/// Which shows the scene is playing right now: the fireworks, the star flare, the sleigh, the snowman's bubble and
/// a new ornament popping. A show starts at a time, is stepped along and is forgotten once it has ended.
nonisolated struct SceneEvents {
    enum Show: Equatable {
        /// `newYear` for the fireworks of the New Year's local midnight, the only ones that bring the greeting.
        case fireworks(duration: Double, newYear: Bool = false)
        case starFlare
        case sleigh
        case bubble
        case ornamentPop

        /// Seconds from the start until nothing of the show can be seen; for the fireworks the time over which bursts
        /// are launched and the life of the last burst's sparks.
        var duration: Double {
            switch self {
            case .fireworks(let duration, _): duration + Fireworks.longestLife
            case .starFlare: StarFlare.duration
            case .sleigh: Sleigh.duration
            case .bubble: Bubble.duration
            case .ornamentPop: Ornaments.popDuration
            }
        }
    }

    static let midnightFireworks: Double = 60
    static let menuFireworks: Double = 15

    /// The overlay size the fireworks are planned for.
    var size: SIMD2<Float>
    private(set) var fireworks: Fireworks?
    private(set) var sleigh: Sleigh?
    /// Whether the running fireworks are the New Year's.
    private var greetsNewYear = false
    private var flareStart: Double?
    private var bubbleStart: Double?
    private var popStart: Double?
    private let seed: UInt64
    private var count: UInt64 = 0

    init(seed: UInt64, size: SIMD2<Float>) {
        self.seed = seed
        self.size = size
    }

    private mutating func nextSeed() -> UInt64 {
        count &+= 1
        return seed &+ count &* 0x9E37_79B9_7F4A_7C15
    }

    /// Starts the show at `time` unless the same kind of show is still running.
    mutating func play(_ show: Show, at time: Double) {
        switch show {
        case .fireworks(let duration, let newYear):
            // The New Year arriving while fireworks started by hand run brings the greeting to them.
            guard fireworks == nil else {
                greetsNewYear = greetsNewYear || newYear
                return
            }
            var started = Fireworks(seed: nextSeed(), start: time, duration: duration, size: size)
            started.step(to: time)
            fireworks = started
            greetsNewYear = newYear
        case .sleigh:
            guard sleigh == nil else { return }
            var started = Sleigh(seed: nextSeed(), start: time)
            started.step(to: time)
            sleigh = started
        case .starFlare:
            if flareAge(at: time) == nil { flareStart = time }
        case .bubble:
            if bubbleAge(at: time) == nil { bubbleStart = time }
        case .ornamentPop:
            if popAge(at: time) == nil { popStart = time }
        }
    }

    /// Ends the fireworks, the sleigh and the star flare at once; the bubble and the ornament pop go on.
    mutating func endMovingShows() {
        fireworks = nil
        sleigh = nil
        flareStart = nil
    }

    /// Advances the fireworks and the sleigh and forgets every show that has ended.
    mutating func step(to time: Double) {
        fireworks?.step(to: time)
        if fireworks?.isFinished == true { fireworks = nil }
        sleigh?.step(to: time)
        if sleigh?.isFinished == true { sleigh = nil }
        if flareAge(at: time) == nil { flareStart = nil }
        if bubbleAge(at: time) == nil { bubbleStart = nil }
        if popAge(at: time) == nil { popStart = nil }
    }

    func flareAge(at time: Double) -> Double? { Self.age(of: flareStart, at: time, within: StarFlare.duration) }
    func bubbleAge(at time: Double) -> Double? { Self.age(of: bubbleStart, at: time, within: Bubble.duration) }
    func popAge(at time: Double) -> Double? { Self.age(of: popStart, at: time, within: Ornaments.popDuration) }

    /// While the New Year's fireworks run. Fireworks started by hand leave the sign saying what the date says.
    var showsNewYearGreeting: Bool { fireworks != nil && greetsNewYear }

    private static func age(of start: Double?, at time: Double, within duration: Double) -> Double? {
        guard let start else { return nil }
        let age = time - start
        return (0...duration).contains(age) ? age : nil
    }
}
