import Foundation
import simd
import Testing
@testable import XmasTime

private let size = SIMD2<Float>(1512, 982)

private func make(_ p: SnowParameters = .moderate, seed: UInt64 = 7, start: Double = 0) -> SnowSimulation {
    SnowSimulation(size: size, parameters: p, screenCount: 1, seed: seed, startTime: start)
}
private func run(_ sim: inout SnowSimulation, seconds: Double) { for _ in 0..<Int(seconds * 30) { sim.step(dt: 1.0 / 30) } }

@Test func sameSeedSameSnow() {
    var a = make(seed: 7), b = make(seed: 7)
    (0..<120).forEach { _ in a.step(dt: 1.0 / 60); b.step(dt: 1.0 / 60) }
    #expect(a.flakes == b.flakes)
}
@Test func nearFlakesAreBiggerAndFaster() {
    let sim = make(seed: 9)
    let near = sim.flakes.max { $0.depth < $1.depth }!, far = sim.flakes.min { $0.depth < $1.depth }!
    #expect(near.radius > far.radius && near.fallSpeed > far.fallSpeed)
}
@Test func zeroOrNegativeStepChangesNothing() {
    var sim = make(seed: 2); let before = sim.flakes
    sim.step(dt: 0); sim.step(dt: -1)
    #expect(sim.flakes == before)
}
@Test func crystalsAreTheNearFlakes() {
    let sim = make(seed: 9)
    #expect(sim.flakes.allSatisfy { $0.isCrystal == ($0.radius >= 2.6) })
    #expect(sim.flakes.contains { $0.isCrystal } && sim.flakes.contains { !$0.isCrystal })
}
@Test func crystalsStartAtTheNamedRadius() {
    func flake(_ radius: Float) -> Snowflake { Snowflake(position: .zero, depth: 1, radius: radius, fallSpeed: 1, phase: 0, rotation: 0, spin: 0, impulse: .zero) }
    #expect(Snowflake.crystalRadius == 2.6 && !flake(2.59).isCrystal && flake(2.6).isCrystal)
}

@Test func differentSeedsGiveDifferentSnow() { #expect(make(seed: 1).flakes != make(seed: 2).flakes) }
@Test func startsWithTheModerateCount() { #expect(make().flakes.count == 199) }
@Test func countFollowsParameters() {
    var sim = make()
    sim.parameters = .blizzard; sim.step(dt: 1.0 / 30)
    #expect(sim.flakes.count == 1200)
    sim.parameters = .light; run(&sim, seconds: 150)
    #expect(sim.flakes.count == 66)
}
@Test func rapidParameterChangesStayWithinTheCap() {
    var sim = make()
    (0..<600).forEach { i in
        sim.parameters = [.light, .blizzard, .moderate, .heavy][i % 4]
        sim.step(dt: 1.0 / 30)
        #expect(sim.flakes.count <= 1200)
    }
    sim.parameters = .moderate; run(&sim, seconds: 150)
    #expect(sim.flakes.count == 199)
}
@Test func flakesStayAboveTheGroundAndInsideTheMargins() {
    var sim = make(.blizzard); run(&sim, seconds: 60)
    sim.flakes.forEach { f in
        #expect(f.position.y + f.radius <= sim.groundY + f.fallSpeed * 1.4 / 30 + 0.01)
        #expect(f.position.x >= -SnowSimulation.margin && f.position.x <= size.x + SnowSimulation.margin)
        #expect(f.position.x.isFinite && f.position.y.isFinite && f.rotation.isFinite)
    }
}
@Test func driftGrowsWhereSnowLands() {
    var sim = make(); run(&sim, seconds: 300)
    let mean = sim.drift.heights.reduce(0, +) / Float(sim.drift.heights.count)
    #expect(mean > 5 && mean < 14)                  // about 0.03 points per second
    #expect(sim.drift.heights.max()! <= Drift.maxHeight)
}
@Test func heavierSnowBuildsTheDriftFaster() {
    var calm = make(.light), storm = make(.blizzard)
    run(&calm, seconds: 60); run(&storm, seconds: 60)
    #expect(storm.drift.heights.reduce(0, +) > 3 * calm.drift.heights.reduce(0, +))
}
@Test func pointerClearsTheSnowAroundIt() {
    var free = make(.blizzard), pushed = make(.blizzard)
    let pointer = SIMD2<Float>(756, 400); pushed.cursor = pointer
    var nearFree = 0, nearPushed = 0
    (0..<300).forEach { _ in
        free.step(dt: 1.0 / 30); pushed.step(dt: 1.0 / 30)
        nearFree += free.flakes.filter { simd_distance($0.position, pointer) < 40 }.count
        nearPushed += pushed.flakes.filter { simd_distance($0.position, pointer) < 40 }.count
    }
    #expect(nearFree > 0 && nearPushed * 2 < nearFree)
}
@Test func impulseDecaysAfterCursorLeaves() {
    var sim = make(.blizzard); sim.cursor = SIMD2(756, 400); run(&sim, seconds: 5)
    #expect(sim.flakes.contains { simd_length($0.impulse) > 1 })
    sim.cursor = nil; run(&sim, seconds: 5)
    #expect(sim.flakes.allSatisfy { simd_length($0.impulse) < 0.01 })
}
@Test func nearFlakesTurn() {
    var sim = make(); let before = sim.flakes.map(\.rotation); sim.step(dt: 0.5)
    #expect(zip(before, sim.flakes.map(\.rotation)).contains { $0 != $1 })
}
@Test func longUptimeKeepsAdvancing() {
    var sim = make(start: 1.0e7)
    let t0 = sim.time, x0 = sim.flakes[0].position.x
    sim.step(dt: 1.0 / 60)
    #expect(abs((sim.time - t0) - 1.0 / 60) < 1e-6)
    #expect(sim.flakes[0].position.x != x0)
}
@Test func degenerateSizesAreSafe() {
    [SIMD2<Float>.zero, SIMD2(-5, 900), SIMD2(.nan, 900), SIMD2(.infinity, 900)].forEach { bad in
        var sim = SnowSimulation(size: bad, parameters: .blizzard, screenCount: 1, seed: 4)
        sim.cursor = SIMD2(10, 10); sim.step(dt: 1.0 / 60)
        #expect(sim.flakes.isEmpty)
    }
    var tiny = SnowSimulation(size: SIMD2(2, 2), parameters: .moderate, screenCount: 1, seed: 4)
    (0..<600).forEach { _ in tiny.step(dt: 1.0 / 60) }
    #expect(tiny.flakes.allSatisfy { $0.position.x.isFinite && $0.position.y.isFinite })
}
@Test func resizingTheHeightKeepsTheSnow() {
    var sim = make(); run(&sim, seconds: 60)
    let flakes = sim.flakes, drift = sim.drift
    sim.setSize(SIMD2(1512, 962))                                   // the Dock grew by 20 points
    #expect(sim.groundY == 962 && sim.flakes == flakes && sim.drift == drift)
    run(&sim, seconds: 5)
    #expect(sim.flakes.allSatisfy { $0.position.y + $0.radius <= sim.groundY + $0.fallSpeed * 1.4 / 30 + 0.01 })
}
@Test func resizingTheWidthKeepsTheDriftThatFits() {
    var sim = make(); run(&sim, seconds: 60)
    let flakes = sim.flakes, heights = sim.drift.heights
    sim.setSize(SIMD2(1800, 982))
    #expect(sim.flakes == flakes)
    #expect(sim.drift.heights.count == Drift(width: 1800).heights.count)
    #expect(Array(sim.drift.heights.prefix(190)) == heights && sim.drift.heights.dropFirst(190).allSatisfy { $0 == 0 })
    run(&sim, seconds: 150)
    #expect(sim.flakes.count == SnowParameters.moderate.flakeCount(for: SIMD2(1800, 982), screenCount: 1))
}
@Test func resizingToNonsenseIsSafe() {
    var sim = make(.blizzard); run(&sim, seconds: 5)
    [SIMD2<Float>.zero, SIMD2(.nan, 900), SIMD2(-5, .infinity)].forEach { bad in
        sim.setSize(bad); sim.step(dt: 1.0 / 60)
        #expect(sim.flakes.allSatisfy { $0.position.x.isFinite && $0.position.y.isFinite })
    }
    sim.setSize(size); run(&sim, seconds: 150)
    #expect(sim.flakes.count == 1200)
}
@Test func steppingDownKeepsTheSkyPopulated() {
    var sim = make(.blizzard); run(&sim, seconds: 30)
    sim.parameters = .light
    var fewest = Int.max
    (0..<1800).forEach { _ in
        sim.step(dt: 1.0 / 30)
        fewest = min(fewest, sim.flakes.filter { $0.position.y >= 0 && $0.position.y < 300 }.count)
    }
    #expect(fewest >= 8)
}
@Test func flakesLandOnTheHill() {
    var simulation = SnowSimulation(size: SIMD2(400, 300), parameters: .blizzard, screenCount: 1, seed: 3)
    simulation.setDriftBase { _ in 200 }                                     // the ground now stands 200 points high everywhere
    #expect(simulation.drift.height(at: 100) == 200)
    (0..<120).forEach { _ in simulation.step(dt: 1.0 / 60) }
    let onScreen = simulation.flakes.filter { $0.position.x >= 0 && $0.position.x <= 400 }   // the margins beside the screen have no ground under them
    #expect(!onScreen.isEmpty && onScreen.allSatisfy { $0.position.y < 300 - 200 })           // nothing falls through the hill
    #expect(simulation.drift.heights.contains { $0 > 0 })                    // and snow gathers on top
}

@Test func withoutTheDriftNoSnowCollects() {
    var s = make(.blizzard)
    run(&s, seconds: 30)
    #expect(s.drift.heights.contains { $0 > 0 })
    s.setDriftBase { _ in 20 }
    s.collectsDrift = false
    #expect(s.drift.heights.allSatisfy { $0 == 0 } && s.drift.base.allSatisfy { $0 == 20 })
    run(&s, seconds: 30)
    #expect(s.drift.heights.allSatisfy { $0 == 0 })
}
