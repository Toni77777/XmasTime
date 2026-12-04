import Foundation
import simd

/// A seeded show of firework bursts: sparks fly out, slow down and fall.
nonisolated struct Fireworks {
    struct Particle: Equatable {
        var position: SIMD2<Float>
        var velocity: SIMD2<Float>
        var age: Float
        var life: Float
        var hue: Float
        var burst: Int
    }

    private struct Burst {
        var time: Double
        var position: SIMD2<Float>
        var hue: Float
    }

    static let particlesPerBurst = 80
    /// Seconds the longest-lived spark of a burst lasts.
    static let longestLife: Double = 1.8

    private(set) var particles: [Particle] = []
    private(set) var burstsLaunched = 0
    private var bursts: [Burst] = []
    private var random: SeededRandom
    private var lastTime: Double?

    init(seed: UInt64, start: Double, duration: Double, size: SIMD2<Float>) {
        random = SeededRandom(seed: seed)
        var t = start
        while t <= start + duration {
            let x = Float.random(in: 0.12...0.88, using: &random) * size.x
            let y = Float.random(in: 0.14...0.5, using: &random) * size.y
            let hue = Float.random(in: 0...360, using: &random)
            bursts.append(Burst(time: t, position: SIMD2(x, y), hue: hue))
            t += Double.random(in: 0.35...0.85, using: &random)
        }
    }

    /// Launches the bursts that are due and moves the sparks on. The first call only records the time; a time
    /// before the last one does nothing.
    mutating func step(to time: Double) {
        guard let last = lastTime else {
            lastTime = time
            return
        }
        guard time >= last else { return }
        lastTime = time
        let dt = Float(min(max(time - last, 0), 0.1))
        let drag = Float(pow(0.22, Double(dt)))
        var kept = 0
        for i in particles.indices {
            var p = particles[i]
            p.velocity = p.velocity * drag + SIMD2<Float>(0, 55 * dt)
            p.position += p.velocity * dt
            p.age += dt
            if p.age <= p.life {
                particles[kept] = p
                kept += 1
            }
        }
        if kept < particles.count { particles.removeLast(particles.count - kept) }
        while burstsLaunched < bursts.count, bursts[burstsLaunched].time <= time {
            launch(burstsLaunched)
            burstsLaunched += 1
        }
    }

    private mutating func launch(_ index: Int) {
        let burst = bursts[index]
        particles.reserveCapacity(particles.count + Self.particlesPerBurst)
        for _ in 0..<Self.particlesPerBurst {
            let angle = Float.random(in: 0..<(2 * Float.pi), using: &random)
            let speed = Float.random(in: 40...190, using: &random)
            let life = Float.random(in: 1.1...1.8, using: &random)
            let hue = burst.hue + Float.random(in: -18...18, using: &random)
            particles.append(Particle(position: burst.position,
                                      velocity: SIMD2(cos(angle), sin(angle)) * speed,
                                      age: 0, life: life, hue: hue, burst: index))
        }
    }

    /// Once the show has reached its last burst and the sparks of that burst are gone.
    var isFinished: Bool {
        guard let last = lastTime, let final = bursts.last else { return lastTime != nil }
        return last >= final.time + Self.longestLife
    }

    func append(unit: Float, isDark: Bool, into glow: inout [ShapeVertex]) {
        guard unit > 0 else { return }
        let lightness: Float = isDark ? 0.65 : 0.45
        for p in particles {
            let k = max(0, 1 - p.age / p.life)
            let rgb = Self.rgb(hue: p.hue, saturation: 1, lightness: lightness)
            ShapeMesh.streak(from: p.position - 0.03 * p.velocity, to: p.position, width: (2.2 * k) * unit + 0.4,
                             paint: .solid(SIMD4(rgb.x, rgb.y, rgb.z, k)), into: &glow)
        }
    }

    /// Standard HSL to RGB; hue in degrees, wrapped into 0..<360.
    private static func rgb(hue: Float, saturation s: Float, lightness l: Float) -> SIMD3<Float> {
        var h = hue.truncatingRemainder(dividingBy: 360)
        if h < 0 { h += 360 }
        let c = (1 - abs(2 * l - 1)) * s
        let x = c * (1 - abs((h / 60).truncatingRemainder(dividingBy: 2) - 1))
        let m = l - c / 2
        let sector = Int(h / 60)
        let base: SIMD3<Float>
        switch sector {
        case 0: base = SIMD3(c, x, 0)
        case 1: base = SIMD3(x, c, 0)
        case 2: base = SIMD3(0, c, x)
        case 3: base = SIMD3(0, x, c)
        case 4: base = SIMD3(x, 0, c)
        default: base = SIMD3(c, 0, x)
        }
        return base + SIMD3(repeating: m)
    }
}
