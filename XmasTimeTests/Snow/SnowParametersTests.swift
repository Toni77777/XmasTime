import Foundation
import simd
import Testing
@testable import XmasTime

@Test func presetsGiveTheDesignedCounts() {
    let ref = SIMD2<Float>(1512, 982)
    #expect(SnowParameters.light.flakeCount(for: ref, screenCount: 1) == 66)
    #expect(SnowParameters.moderate.flakeCount(for: ref, screenCount: 1) == 199)
    #expect(SnowParameters.heavy.flakeCount(for: ref, screenCount: 1) == 530)
    #expect(SnowParameters.blizzard.flakeCount(for: ref, screenCount: 1) == 1200)
}
@Test func countRespectsTheGlobalCap() {
    let big = SIMD2<Float>(3024, 1964)
    #expect(SnowParameters.blizzard.flakeCount(for: big, screenCount: 1) == 2000)
    #expect(SnowParameters.blizzard.flakeCount(for: big, screenCount: 2) == 1000)
    #expect(SnowParameters.blizzard.flakeCount(for: big, screenCount: 0) == 2000)
}
@Test func degenerateSizesGiveZero() {
    [SIMD2<Float>.zero, SIMD2(-100, 500), SIMD2(.nan, 500), SIMD2(.infinity, 500), SIMD2(0.5, 500)].forEach { size in
        #expect(SnowParameters.blizzard.flakeCount(for: size, screenCount: 1) == 0)
    }
}
@Test func intensityIsClamped() {
    #expect(SnowParameters(intensity: 7).intensity == 1)
    #expect(SnowParameters(intensity: -1).intensity == 0)
    #expect(SnowParameters(intensity: .nan).intensity == 0)
}
@Test func scalesFollowIntensity() {
    #expect(abs(SnowParameters(intensity: 0).fallSpeedScale - 0.8) < 0.0001 && abs(SnowParameters(intensity: 1).fallSpeedScale - 1.4) < 0.0001)
    #expect(abs(SnowParameters(intensity: 0).windScale - 0.6) < 0.0001 && abs(SnowParameters(intensity: 1).windScale - 1.6) < 0.0001)
}
@Test func calmSnowIsSparseAndSlow() {
    #expect(SnowParameters.calm.intensity == SnowParameters.light.intensity && SnowParameters.calm.speed == 0.5 && SnowParameters.moderate.speed == 1)
    #expect(abs(SnowParameters.calm.fallSpeedScale - 0.5 * SnowParameters.light.fallSpeedScale) < 0.0001)
    #expect(abs(SnowParameters.calm.windScale - 0.5 * SnowParameters.light.windScale) < 0.0001 && SnowParameters.calm != .light)
}
