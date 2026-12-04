import Foundation
import Testing
@testable import XmasTime

private func snow(_ drift: inout Drift, landings: Int, seed: UInt64 = 3) {
    var rng = SeededRandom(seed: seed)
    (0..<landings).forEach { _ in drift.deposit(at: Float.random(in: 0...1512, using: &rng)); drift.relax(dt: 0.09) }
}
private func spread(_ h: [Float]) -> Float { h.max()! - h.min()! }

@Test func startsFlat() {
    let drift = Drift(width: 1512)
    #expect(drift.heights.count == 190 && drift.heights.allSatisfy { $0 == 0 })
}
@Test func depositRaisesColumnAndNeighbours() {
    var drift = Drift(width: 1512); drift.deposit(at: 80)
    #expect(drift.heights[10] == 0.26 && drift.heights[9] == 0.13 && drift.heights[11] == 0.13)
    #expect(abs(drift.heights.reduce(0, +) - 0.52) < 0.0001)
}
@Test func heightInterpolatesBetweenColumns() {
    var drift = Drift(width: 1512); drift.deposit(at: 80)
    #expect(abs(drift.height(at: 84) - 0.195) < 0.0001)
}
@Test func neverExceedsTheMaximum() {
    var drift = Drift(width: 1512)
    (0..<1000).forEach { _ in drift.deposit(at: 80) }
    #expect(drift.heights[10] == drift.caps[10] && drift.heights.max()! <= 60)
}
@Test func settleShrinksAndStopsAtZero() {
    var drift = Drift(width: 1512)
    (0..<10).forEach { _ in drift.deposit(at: 80) }            // column 10 is 2.6
    drift.settle(seconds: 2)
    #expect(abs(drift.heights[10] - 2.5) < 0.0001)
    drift.settle(seconds: 1_000_000)
    #expect(drift.heights.allSatisfy { $0 == 0 })
}
@Test func reposeMovesSnowDownhillAndKeepsIt() {
    var drift = Drift(width: 1512, seed: 1)
    (0..<100).forEach { _ in drift.deposit(at: 400) }          // column 50 is 26, its neighbours 13
    let total = drift.heights.reduce(0, +), peak = drift.heights.max()!
    (0..<400).forEach { _ in drift.relax(dt: 0.1) }
    #expect(drift.heights.max()! < peak && drift.heights[48] > 0)
    #expect(abs(drift.heights.reduce(0, +) - total) < 0.01)
    #expect(zip(drift.heights, drift.heights.dropFirst()).allSatisfy { abs($0 - $1) <= Drift.reposeStep + 0.05 })
}
@Test func gentleSlopesStayPut() {
    var drift = Drift(width: 1512, seed: 1)
    (0..<10).forEach { _ in drift.deposit(at: 400) }           // 2.6 and 1.3: differences under the repose step
    let before = drift.heights
    (0..<50).forEach { _ in drift.relax(dt: 0.1) }
    #expect(drift.heights == before)
}
@Test func edgeColumnsAreCompensated() {
    var drift = Drift(width: 1512, seed: 1)
    drift.deposit(at: 0)
    #expect(abs(drift.heights[0] - 0.52) < 0.0001 && abs(drift.heights[1] - 0.26) < 0.0001)
    drift.deposit(at: 8)                                   // column 1 gives its edge neighbour a doubled share
    #expect(abs(drift.heights[0] - 0.78) < 0.0001 && abs(drift.heights[2] - 0.13) < 0.0001)
}
@Test func strangeInputIsSafe() {
    var drift = Drift(width: 1512)
    drift.deposit(at: -50); drift.deposit(at: 1e9); drift.deposit(at: .nan)
    drift.settle(seconds: -5); drift.settle(seconds: .nan); drift.relax(dt: -1)
    #expect(drift.heights.allSatisfy { $0 == 0 })
    #expect(drift.height(at: .nan) == 0 && drift.height(at: -1) == 0 && drift.height(at: 5000) == 0)
    #expect(Drift(width: 0).heights.count == 2 && Drift(width: -9).heights.count == 2 && Drift(width: .nan).heights.count == 2)
}
@Test func capsFollowTheSeedAndStayInRange() {
    let a = Drift(width: 1512, seed: 1), b = Drift(width: 1512, seed: 1), c = Drift(width: 1512, seed: 2)
    #expect(a.caps == b.caps && a.caps != c.caps && a.caps.count == a.heights.count)
    #expect(a.caps.allSatisfy { $0 >= 39 - 0.001 && $0 <= 60 + 0.001 })
    #expect(spread(a.caps) > 6)
}
@Test func growingDriftIsUneven() {          // about 20 minutes of moderate snow
    var drift = Drift(width: 1512, seed: 1); snow(&drift, landings: 13_200)
    let h = drift.heights
    let smooth = h.indices.map { i -> Float in let r = max(0, i - 6)...min(h.count - 1, i + 6); return h[r].reduce(0, +) / Float(r.count) }
    let rms = (zip(h, smooth).map { ($0 - $1) * ($0 - $1) }.reduce(0, +) / Float(h.count)).squareRoot()
    #expect(rms > 0.8)
    #expect(zip(h, h.dropFirst()).allSatisfy { abs($0 - $1) <= Drift.reposeStep + 1.5 })
    let mean = h.reduce(0, +) / Float(h.count)
    #expect(mean > 22 && mean < 46)
}
@Test func fullDriftIsNotFlat() {            // hours of snow
    var drift = Drift(width: 1512, seed: 1); snow(&drift, landings: 200_000)
    #expect(zip(drift.heights, drift.caps).allSatisfy { $0 <= $1 + 0.001 })
    #expect(spread(drift.heights) > 6 && drift.heights.min()! > 34)
}
@Test func edgesGrowLikeTheMiddle() {
    var drift = Drift(width: 1512, seed: 1); snow(&drift, landings: 6_000)
    let h = drift.heights, mean = h.reduce(0, +) / Float(h.count)
    #expect(abs(h.prefix(3).reduce(0, +) / 3 - mean) < mean * 0.35)
    #expect(abs(h.suffix(3).reduce(0, +) / 3 - mean) < mean * 0.35)
}
@Test func wideningKeepsTheSnowAndCoversTheNewStrip() {
    var drift = Drift(width: 1505, seed: 1)
    (0..<50).forEach { _ in drift.deposit(at: 1500) }
    let heights = drift.heights
    drift.setWidth(1512)
    #expect(drift.heights.count == heights.count && drift.heights == heights)
    #expect(drift.height(at: 1510) > 0)     // outside the drift before the change
}
@Test func growingAndShrinkingKeepsWhatFits() {
    var drift = Drift(width: 1512, seed: 1)
    (0..<200).forEach { _ in drift.deposit(at: 400) }
    (0..<200).forEach { _ in drift.deposit(at: 1500) }
    let heights = drift.heights, caps = drift.caps
    drift.setWidth(1800)
    #expect(drift.heights.count == Drift(width: 1800, seed: 1).heights.count)
    #expect(Array(drift.heights.prefix(190)) == heights && Array(drift.caps.prefix(190)) == caps)
    #expect(drift.heights.dropFirst(190).allSatisfy { $0 == 0 })
    drift.setWidth(1000)
    let count = Drift(width: 1000, seed: 1).heights.count
    #expect(drift.heights.count == count && drift.heights == Array(heights.prefix(count)))
}
@Test func strangeWidthsAreSafe() {
    var drift = Drift(width: 1512, seed: 1)
    [Float.nan, -3, .infinity].forEach { bad in
        drift.setWidth(bad)
        #expect(drift.heights.count == 2)
    }
}
@Test func theGroundUnderTheSnowAddsToTheSurface() {
    var drift = Drift(width: 160, seed: 1)
    #expect(drift.base.allSatisfy { $0 == 0 } && drift.surface == drift.heights)
    drift.setBase { x in x >= 80 ? 50 : 0 }
    #expect(drift.height(at: 40) == 0 && drift.height(at: 120) == 50 && drift.height(at: 76) == 25)      // linear between columns, as for the snow
    (0..<10).forEach { _ in drift.deposit(at: 120) }
    let snow = drift.heights[15]
    #expect(snow > 0 && drift.surface[15] == 50 + snow && drift.height(at: 120) == 50 + snow && drift.base[15] == 50)
    drift.settle(seconds: 100_000)
    #expect(drift.heights.allSatisfy { $0 == 0 } && drift.height(at: 120) == 50)                          // the snow melts, the ground stays
    drift.setBase { _ in -.infinity }
    #expect(drift.base.allSatisfy { $0 == 0 })
    drift.setBase { _ in 30 }
    drift.setWidth(320)
    #expect(drift.base.count == drift.heights.count && drift.base.allSatisfy { $0 == 0 })                 // a new width starts without a hill
}
