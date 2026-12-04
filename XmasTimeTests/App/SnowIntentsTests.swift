import AppIntents
import Foundation
import Testing
@testable import XmasTime

@Test func commandsSwitchTheSnowAndSetTheIntensity() {
    let t = TestDefaults(); defer { t.remove() }
    let state = AppState(), settings = AppSettings(defaults: t.defaults), controls = SnowControls(appState: state, settings: settings)
    controls.run(.turnOff); #expect(!state.isEnabled)
    controls.run(.turnOff); #expect(!state.isEnabled)
    controls.run(.toggle); #expect(state.isEnabled)
    controls.run(.turnOn); #expect(state.isEnabled)
    controls.run(.setIntensity(.blizzard)); #expect(settings.preset == .blizzard)
}
@Test func aToggleRightAfterLaunchLeavesTheSnowOn() {
    let t = TestDefaults(); defer { t.remove() }
    var now: TimeInterval = 100
    let state = AppState(), controls = SnowControls(appState: state, settings: AppSettings(defaults: t.defaults), clock: { now })
    now = 101; controls.run(.toggle); #expect(state.isEnabled)
    now = 103; controls.run(.toggle); #expect(!state.isEnabled)
}
@Test func everyPresetHasAnIntensity() {
    #expect(SnowIntensity.allCases.map(\.rawValue) == SnowPreset.allCases.map(\.rawValue))
}
@Test func theActionsAreNamedForShortcuts() {
    #expect(String(localized: TurnSnowOnIntent.title) == "Turn Snow On" && String(localized: ToggleSnowIntent.title) == "Toggle Snow")
    #expect(String(localized: TurnSnowOffIntent.title) == "Turn Snow Off" && String(localized: SetSnowIntensityIntent.title) == "Set Snow Intensity")
}
@Test func theAppCarriesItsIntentsMetadata() {
    #expect(Bundle.main.url(forResource: "Metadata", withExtension: "appintents") != nil)
}
