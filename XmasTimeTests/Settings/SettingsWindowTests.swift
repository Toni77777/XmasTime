import AppKit
import Testing
@testable import XmasTime

private final class Target: NSObject, MainMenuActions {
    @objc func showAbout(_ sender: Any?) {}
    @objc func showSettings(_ sender: Any?) {}
}

@Test func theSettingsWindowHasSixTabs() {
    let t = TestDefaults(); defer { t.remove() }
    let controller = SettingsWindowController(settings: AppSettings(defaults: t.defaults), appState: AppState(), actions: SettingsActions(),
                                              launchAtLogin: LaunchAtLogin(service: FakeLoginItem()))
    #expect(controller.tabTitles == ["Snow", "Scene", "Countdown", "Sound", "General", "About"] && controller.selectedTab == .snow)
}
@Test func showingAgainFrontsTheSameWindow() {
    let t = TestDefaults(); defer { t.remove() }
    let controller = SettingsWindowController(settings: AppSettings(defaults: t.defaults), appState: AppState(), actions: SettingsActions(),
                                              launchAtLogin: LaunchAtLogin(service: FakeLoginItem()))
    controller.show()
    let first = controller.window
    controller.show(.about)
    #expect(first != nil && controller.window === first && first?.isVisible == true && controller.selectedTab == .about)
    controller.close()
}
@Test func theMainMenuOpensSettingsAndQuits() throws {
    let menu = MainMenu.make(target: Target())
    let app = try #require(menu.items.first?.submenu)
    #expect(app.items.map(\.title) == ["About X-mas Time", "", "Settings…", "", "Hide X-mas Time", "Hide Others", "Show All", "", "Quit X-mas Time"])
    #expect(app.items[2].keyEquivalent == "," && app.items[2].action == #selector(AppDelegate.showSettings(_:)) && app.items[8].keyEquivalent == "q")
    #expect(app.items[5].keyEquivalentModifierMask == [.command, .option] && app.items[0].action == #selector(AppDelegate.showAbout(_:)))
    #expect(menu.items[1].submenu?.items.map(\.title) == ["Minimize", "Close"] && menu.items[1].submenu?.items.map(\.keyEquivalent) == ["m", "w"])
}
@Test func theAboutPaneNamesTheVersionAndTheSource() {
    #expect(AboutInfo.versionLine(shortVersion: "1.0.0", build: "1") == "Version 1.0.0 (1)")
    #expect(AboutInfo.sourceURL.absoluteString == "https://github.com/Toni77777/XmasTime")
}
@Test func theSettingsItemOpensTheWindow() {
    let t = TestDefaults(); defer { t.remove() }
    let delegate = AppDelegate(appState: AppState(), settings: AppSettings(defaults: t.defaults), makeOverlay: { OverlayController(device: nil, screens: { [] }, localTime: $0) },
                               loginItem: FakeLoginItem())
    delegate.showSettings(nil)
    #expect(delegate.settingsWindow.window?.isVisible == true && delegate.settingsWindow.selectedTab == .snow)
    delegate.showAbout(nil)
    #expect(delegate.settingsWindow.selectedTab == .about)
    delegate.settingsWindow.close()
}
