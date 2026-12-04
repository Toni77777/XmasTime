import Foundation
import Testing
@testable import XmasTime

@Test func theAutopauseTableHolds() {
    let table: [(SystemConditions, AutopauseRules, AutopauseReason?)] = [
        (SystemConditions(), AutopauseRules(), nil),
        (SystemConditions(isLowPowerMode: true), AutopauseRules(), .lowPowerMode),
        (SystemConditions(isLowPowerMode: true), AutopauseRules(pausesInLowPowerMode: false), nil),
        (SystemConditions(isOnBattery: true), AutopauseRules(), nil),
        (SystemConditions(isOnBattery: true), AutopauseRules(pausesOnBattery: true), .battery),
        (SystemConditions(isLowPowerMode: true, isOnBattery: true), AutopauseRules(pausesOnBattery: true), .lowPowerMode),
        (SystemConditions(isScreenLocked: true, areScreensAsleep: true), AutopauseRules(), .screenLocked),
        (SystemConditions(isSessionInactive: true), AutopauseRules(), .screenLocked),
        (SystemConditions(areScreensAsleep: true, thermal: .critical), AutopauseRules(), .screensAsleep),
        (SystemConditions(isLowPowerMode: true, thermal: .critical), AutopauseRules(), .heat),
        (SystemConditions(thermal: .serious), AutopauseRules(), nil),
        (SystemConditions(reducesMotion: true), AutopauseRules(), nil)
    ]
    table.forEach { conditions, rules, expected in
        #expect(rules.reason(for: conditions) == expected, "\(conditions) \(rules)")
    }
}
@Test func theFrameRateFollowsHeatAndRest() {
    #expect(FrameRate.preferred(base: 60, thermal: .nominal, resting: false) == 60 && FrameRate.preferred(base: 60, thermal: .fair, resting: false) == 60)
    #expect(FrameRate.preferred(base: 60, thermal: .serious, resting: false) == 30 && FrameRate.preferred(base: 30, thermal: .critical, resting: false) == 15)
    #expect(FrameRate.preferred(base: 60, thermal: .serious, resting: true) == 2 && FrameRate.resting == 2)
}
@Test func thermalLevelsFollowTheSystem() {
    #expect([ProcessInfo.ThermalState.nominal, .fair, .serious, .critical].map(ThermalLevel.init) == [.nominal, .fair, .serious, .critical])
    #expect(ThermalLevel.serious > .fair)
}
