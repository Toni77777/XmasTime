import Foundation
import Testing
@testable import XmasTime

@Test func defaultsFollowTheDesign() {
    let t = TestDefaults(); defer { t.remove() }
    let s = AppSettings(defaults: t.defaults)
    #expect(s.preset == .moderate && s.avoidsPointer && s.showsTreeAndSnowman && s.sceneScreen == 0 && s.corner == .right)
    #expect(s.showsGarland && s.lightPattern == .twinkle && s.lightPalette == .multi && s.showsDrift && s.hourlySleigh)
    #expect(s.holiday == .christmas && s.showsSign && s.layer == .behindWindows && s.showsMenuBarIcon && s.showsMenuBarDays && s.usesHotKey)
    #expect(s.pausesInLowPowerMode && !s.pausesOnBattery)
}
@Test func everySettingIsSavedAndReadBack() {
    let t = TestDefaults(); defer { t.remove() }
    let s = AppSettings(defaults: t.defaults)
    s.preset = .blizzard; s.avoidsPointer = false; s.showsTreeAndSnowman = false; s.sceneScreen = 7; s.corner = .left
    s.showsGarland = false; s.lightPattern = .chase; s.lightPalette = .candy; s.showsDrift = false; s.hourlySleigh = false
    s.holiday = .newYear; s.showsSign = false; s.layer = .aboveWindows; s.showsMenuBarIcon = false; s.showsMenuBarDays = false; s.usesHotKey = false
    s.pausesInLowPowerMode = false; s.pausesOnBattery = true
    let r = AppSettings(defaults: t.defaults)
    #expect(r.preset == .blizzard && !r.avoidsPointer && !r.showsTreeAndSnowman && r.sceneScreen == 7 && r.corner == .left)
    #expect(!r.showsGarland && r.lightPattern == .chase && r.lightPalette == .candy && !r.showsDrift && !r.hourlySleigh)
    #expect(r.holiday == .newYear && !r.showsSign && r.layer == .aboveWindows && !r.showsMenuBarIcon && !r.showsMenuBarDays && !r.usesHotKey)
    #expect(!r.pausesInLowPowerMode && r.pausesOnBattery)
}
@Test func unreadableValuesFallBackToTheDefaults() {
    let t = TestDefaults(); defer { t.remove() }
    let junk: [String: Any] = ["preset": "storm", "corner": "middle", "lightPattern": 3, "lightPalette": "neon", "layer": "sideways", "holiday": "easter", "sceneScreen": "two"]
    junk.forEach { t.defaults.set($0.value, forKey: $0.key) }
    let s = AppSettings(defaults: t.defaults)
    #expect(s.preset == .moderate && s.corner == .right && s.lightPattern == .twinkle && s.lightPalette == .multi)
    #expect(s.layer == .behindWindows && s.holiday == .christmas && s.sceneScreen == 0)
}
@Test func launchArgumentStringsAreRead() {
    let t = TestDefaults(); defer { t.remove() }
    t.defaults.set("NO", forKey: "showsGarland"); t.defaults.set("aboveWindows", forKey: "layer"); t.defaults.set("2", forKey: "sceneScreen")
    let s = AppSettings(defaults: t.defaults)
    #expect(!s.showsGarland && s.layer == .aboveWindows && s.sceneScreen == 2)
}
@Test func onlyARealChangeIsSavedAndReported() {
    let t = TestDefaults(); defer { t.remove() }
    let s = AppSettings(defaults: t.defaults); var changes = 0
    s.onChange = { changes += 1 }
    s.showsGarland = true
    #expect(changes == 0 && t.defaults.object(forKey: "showsGarland") == nil)
    s.showsGarland = false; s.preset = .heavy
    #expect(changes == 2 && t.defaults.object(forKey: "showsGarland") as? Bool == false && t.defaults.string(forKey: "preset") == "heavy")
}
@Test func theThemeIsSavedAndReadBack() {
    let t = TestDefaults(); defer { t.remove() }
    let s = AppSettings(defaults: t.defaults)
    #expect(s.theme == .classic && s.sceneOptions.theme == .classic)
    s.theme = .frost
    #expect(t.defaults.string(forKey: "theme") == "frost" && AppSettings(defaults: t.defaults).theme == .frost)
}
@Test func anUnknownThemeFallsBackToClassic() {
    let t = TestDefaults(); defer { t.remove() }
    t.defaults.set("winter", forKey: "theme")
    #expect(AppSettings(defaults: t.defaults).theme == .classic)
    t.defaults.set(7, forKey: "theme")
    #expect(AppSettings(defaults: t.defaults).theme == .classic)
}
@Test func theMelodySettingsStartOffAndHalfLoud() {
    let t = TestDefaults(); defer { t.remove() }
    let s = AppSettings(defaults: t.defaults)
    #expect(!s.hourlyMelody && s.melodyVolume == 0.5)
    s.hourlyMelody = true; s.melodyVolume = 0.8
    #expect(t.defaults.bool(forKey: "hourlyMelody") && t.defaults.double(forKey: "melodyVolume") == 0.8)
}
@Test func theVolumeIsReadFromNumbersAndTextAndKeptInRange() {
    let t = TestDefaults(); defer { t.remove() }
    let cases: [(Any, Double)] = [("0.1", 0.1), (0.3, 0.3), ("loud", 0.5), (7, 1), (-1, 0), (Double.nan, 0.5)]
    cases.forEach { stored, expected in
        t.defaults.set(stored, forKey: "melodyVolume")
        #expect(AppSettings(defaults: t.defaults).melodyVolume == expected, "\(stored)")
    }
    #expect((t.defaults.object(forKey: "melodyVolume") as? NSNumber)?.doubleValue.isNaN == true)   // NaN was kept, not read as a missing value
}

@Test func theHolidayIsReadFromItsKeyAndFallsBackToChristmas() {
    let t = TestDefaults(); defer { t.remove() }
    #expect(AppSettings(defaults: t.defaults).holiday == .christmas)
    t.defaults.set("newYear", forKey: "holiday"); #expect(AppSettings(defaults: t.defaults).holiday == .newYear)
    t.defaults.set("easter", forKey: "holiday"); #expect(AppSettings(defaults: t.defaults).holiday == .christmas)
    t.defaults.set("orthodoxChristmas", forKey: "holiday"); #expect(AppSettings(defaults: t.defaults).holiday == .christmas)   // January 7, no longer offered
}
@Test func everySettingIsStoredUnderItsPropertysName() {
    let t = TestDefaults(); defer { t.remove() }
    let s = AppSettings(defaults: t.defaults)
    s.preset = .blizzard; s.avoidsPointer = false; s.showsTreeAndSnowman = false; s.sceneScreen = 7; s.corner = .left
    s.showsGarland = false; s.lightPattern = .steady; s.lightPalette = .warm; s.showsDrift = false; s.hourlySleigh = false
    s.theme = .frost; s.holiday = .newYear; s.showsSign = false; s.layer = .aboveWindows; s.pausesInLowPowerMode = false
    s.pausesOnBattery = true; s.showsMenuBarIcon = false; s.showsMenuBarDays = false; s.usesHotKey = false
    s.hourlyMelody = true; s.melodyVolume = 0.25
    let names = ["preset", "avoidsPointer", "showsTreeAndSnowman", "sceneScreen", "corner", "showsGarland", "lightPattern",
                 "lightPalette", "showsDrift", "hourlySleigh", "theme", "holiday", "showsSign", "layer", "pausesInLowPowerMode",
                 "pausesOnBattery", "showsMenuBarIcon", "showsMenuBarDays", "usesHotKey", "hourlyMelody", "melodyVolume"]
    #expect(names.allSatisfy { t.defaults.object(forKey: $0) != nil })
}
