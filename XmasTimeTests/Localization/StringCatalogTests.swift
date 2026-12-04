import Foundation
import Testing
@testable import XmasTime

/// Keys added since the catalog was created. A key missing from the compiled catalog returns the sentinel.
@Test func everyNewStringIsInTheCatalog() {
    let keys: [String] = [                                              // every new key is appended here
        "menu.quit", "menu.snowIntensity", "sign.days", "settings.scene.mainScreen", "settings.scene.disconnectedScreen",
        "settings.tab.snow", "settings.tab.scene", "settings.tab.countdown", "settings.tab.general", "settings.tab.about",
        "settings.snow.metalUnavailable", "settings.snow.intensity", "settings.snow.avoidsPointer",
        "settings.scene.treeAndSnowman", "settings.scene.screen", "settings.scene.corner", "settings.scene.corner.right", "settings.scene.corner.left",
        "settings.scene.garland", "settings.scene.lights", "settings.lights.twinkle", "settings.lights.wave", "settings.lights.chase", "settings.lights.steady",
        "settings.scene.palette", "settings.palette.multi", "settings.palette.warm", "settings.palette.candy",
        "settings.scene.drift", "settings.scene.hourlySleigh", "menu.showFireworks", "menu.showSleigh",
        "settings.countdown.holiday", "settings.holiday.christmas", "settings.holiday.newYear", "settings.countdown.sign",
        "settings.general.layer", "settings.general.menuBarIcon", "settings.general.menuBarDays", "menu.layer.behind", "menu.layer.above", "menu.treeAndSnowman", "menu.layer",
        "settings.about.version", "settings.about.license", "settings.about.source",
        "mainMenu.about", "menu.settings", "mainMenu.hide", "mainMenu.hideOthers", "mainMenu.showAll", "mainMenu.window", "mainMenu.minimize", "mainMenu.close",
        "settings.general.hotKey", "settings.general.hotKeyTaken",
        "settings.general.openAtLogin", "settings.general.openLoginItems", "settings.general.loginNeedsApproval", "settings.general.loginFailed",
        "Turn Snow On", "Turn Snow Off", "Toggle Snow", "Set Snow Intensity", "Intensity", "Snow Intensity",
        "Light", "Moderate", "Heavy", "Blizzard", "Set snow intensity to ${intensity}",
        "settings.general.loginNotEnabled", "settings.general.loginRemovalFailed",
        "settings.general.pauseLowPower", "settings.general.pauseOnBattery",
        "pause.screenLocked", "pause.screensAsleep", "pause.heat", "pause.lowPowerMode", "pause.battery", "pause.fullScreen",
        "settings.scene.theme",
        "settings.tab.sound", "settings.sound.hourlyMelody", "settings.sound.volume", "settings.sound.playMelody", "settings.sound.footer"
    ] + ThemeID.allCases.map { "settings.theme.\($0.rawValue)" }           // every theme's title, so a new theme needs its entry
    let missing = keys.filter { Bundle.main.localizedString(forKey: $0, value: "\u{1}missing", table: "Localizable") == "\u{1}missing" }
    #expect(missing.isEmpty, "\(missing)")
}
