import Testing
@testable import XmasTime

@Test func shadowStrengthFollowsAppearance() {
    #expect(SnowFrame.shadowStrength(isDark: true) == SnowFrame.shadowStrengthDark)
    #expect(SnowFrame.shadowStrength(isDark: false) == SnowFrame.shadowStrengthLight)
}
@Test func flakesAreSplitIntoFarAndNear() {
    func flake(_ depth: Float, _ x: Float) -> Snowflake {
        Snowflake(position: SIMD2(x, 0), depth: depth, radius: 1, fallSpeed: 1, phase: 0, rotation: 0, spin: 0, impulse: .zero)
    }
    var instances: [FlakeInstance] = []
    let nearStart = FlakeInstance.split([flake(0.9, 1), flake(0.1, 2), flake(0.45, 3), flake(0.44, 4)], into: &instances)
    #expect(nearStart == 2 && instances.map(\.center.x) == [2, 4, 1, 3])
    let noneNear = FlakeInstance.split([], into: &instances)
    #expect(noneNear == 0 && instances.isEmpty)                       // the earlier flakes are replaced
}
