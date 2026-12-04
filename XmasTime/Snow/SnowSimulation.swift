import Foundation
import simd

nonisolated struct SnowSimulation {
    static let margin: Float = 40
    static let cursorRadius: Float = 85
    /// Points per second squared at the pointer.
    static let cursorPush: Float = 900

    private(set) var size: SIMD2<Float>
    private(set) var flakes: [Snowflake]
    private(set) var drift: Drift
    private(set) var time: Double
    var parameters: SnowParameters
    var screenCount: Int
    /// Overlay coordinates; nil when the pointer is elsewhere.
    var cursor: SIMD2<Float>?
    /// False: landings deposit nothing, and turning it off takes the snow on the ground away.
    var collectsDrift = true {
        didSet { if oldValue, !collectsDrift { drift.clearSnow() } }
    }
    private var random: SeededRandom

    /// The line flakes land on: the bottom edge.
    var groundY: Float { size.y }

    init(size: SIMD2<Float>, parameters: SnowParameters, screenCount: Int, seed: UInt64, startTime: Double = 0) {
        let usable = Self.sanitized(size)
        self.size = usable
        self.parameters = parameters
        self.screenCount = screenCount
        time = startTime
        drift = Drift(width: usable.x, seed: seed)
        random = SeededRandom(seed: seed)
        flakes = []
        let count = parameters.flakeCount(for: usable, screenCount: screenCount)
        flakes.reserveCapacity(count)
        for _ in 0..<count {
            let y = randomValue(between: 0, and: groundY)
            flakes.append(makeFlake(y: y))
        }
    }

    mutating func step(dt: Float) {
        guard dt > 0 else { return }
        time += Double(dt)
        let wind = Wind.speed(at: time, scale: parameters.windScale)
        let target = parameters.flakeCount(for: size, screenCount: screenCount)
        while flakes.count < target {
            let y = randomValue(between: -size.y, and: 0)
            flakes.append(makeFlake(y: y))
        }
        let impulseDecay = pow(Float(0.02), dt)
        let speedScale = parameters.fallSpeedScale
        var next: [Snowflake] = []
        next.reserveCapacity(target)
        // Above the target, only flakes past the target index are removed when they land,
        // so the rest keep respawning at the top and the sky never empties.
        for (index, var flake) in flakes.enumerated() {
            let k = 0.35 + 0.9 * flake.depth
            let sway = Float(cos(time * 1.3 + Double(flake.phase)))
            let velocity = SIMD2(wind * k + sway * 10 * k + flake.impulse.x,
                                 flake.fallSpeed * speedScale + flake.impulse.y)
            flake.position += velocity * dt
            flake.rotation += flake.spin * dt
            flake.impulse *= impulseDecay
            if let cursor {
                let d = simd_distance(flake.position, cursor)
                if d > 0, d < Self.cursorRadius {
                    flake.impulse += (flake.position - cursor) / d * (1 - d / Self.cursorRadius) * Self.cursorPush * dt
                }
            }
            flake.position.x = wrappedX(flake.position.x)
            if flake.position.y + flake.radius >= groundY - drift.height(at: flake.position.x) {
                if collectsDrift { drift.deposit(at: flake.position.x) }
                if index >= target { continue }
                flake = makeFlake(y: nil)
            }
            next.append(flake)
        }
        flakes = next
        drift.relax(dt: dt)
    }

    /// Changes the size in place and keeps the flakes, the time and the parameters: on the next step
    /// flakes wrap to the new width and those below the new bottom edge land. The drift keeps
    /// what still fits.
    mutating func setSize(_ newSize: SIMD2<Float>) {
        size = Self.sanitized(newSize)
        drift.setWidth(size.x)
    }

    /// Forwards to `drift.setBase`.
    mutating func setDriftBase(_ height: (Float) -> Float) {
        drift.setBase(height)
    }

    /// Forwards to `drift.settle`.
    mutating func settleDrift(seconds: Float) {
        drift.settle(seconds: seconds)
    }

    /// Negative, NaN and infinite sides become 0.
    private static func sanitized(_ size: SIMD2<Float>) -> SIMD2<Float> {
        SIMD2(sanitized(size.x), sanitized(size.y))
    }

    private static func sanitized(_ value: Float) -> Float {
        value.isFinite && value > 0 ? value : 0
    }

    /// Wraps x into `-margin ... width + margin`.
    private func wrappedX(_ x: Float) -> Float {
        let low = -Self.margin
        let span = size.x + 2 * Self.margin
        let offset = (x - low).truncatingRemainder(dividingBy: span)
        return low + (offset < 0 ? offset + span : offset)
    }

    /// Uniform in the closed range between `a` and `b`, in either order.
    private mutating func randomValue(between a: Float, and b: Float) -> Float {
        Float.random(in: min(a, b)...max(a, b), using: &random)
    }

    /// Creates a random flake. With `y == nil` it starts just above the top edge.
    private mutating func makeFlake(y: Float?) -> Snowflake {
        let depth = randomValue(between: 0, and: 1)
        let radius = 0.9 + depth * depth * 4.2
        let x = randomValue(between: -Self.margin, and: size.x + Self.margin)
        let startY = y ?? randomValue(between: -30, and: -radius)
        return Snowflake(
            position: SIMD2(x, startY),
            depth: depth,
            radius: radius,
            fallSpeed: 20 + depth * 62,
            phase: randomValue(between: 0, and: 2 * .pi),
            rotation: randomValue(between: 0, and: 2 * .pi),
            spin: randomValue(between: -1, and: 1),
            impulse: .zero)
    }
}
