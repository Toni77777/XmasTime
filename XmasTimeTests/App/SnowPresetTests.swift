import Testing
@testable import XmasTime

@Test func presetsMapToParameters() {
    #expect(SnowPreset.allCases.map(\.parameters) == [.light, .moderate, .heavy, .blizzard])
    #expect(SnowPreset.allCases.map(\.title) == ["Light", "Moderate", "Heavy", "Blizzard"])
}
@Test func everySliderPositionIsAPresetAndBack() {
    #expect([0.0, 1, 2, 3].map(SnowPreset.init(sliderPosition:)) == SnowPreset.allCases)
    #expect(SnowPreset.allCases.map(\.sliderPosition) == [0, 1, 2, 3])
    #expect(SnowPreset(sliderPosition: 1.6) == .heavy && SnowPreset(sliderPosition: -1) == .light && SnowPreset(sliderPosition: 9) == .blizzard)
}
