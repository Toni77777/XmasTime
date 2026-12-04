import AppKit
import Testing
@testable import XmasTime

private final class Target: NSObject, SnowMenuActions, MainMenuActions {
    @objc func toggleSnow(_ sender: Any?) {}
    @objc func choosePreset(_ sender: NSMenuItem) {}
    @objc func toggleTreeAndSnowman(_ sender: Any?) {}
    @objc func chooseLayer(_ sender: NSMenuItem) {}
    @objc func showFireworks(_ sender: Any?) {}
    @objc func showSleigh(_ sender: Any?) {}
    @objc func showSettings(_ sender: Any?) {}
    @objc func showAbout(_ sender: Any?) {}
}
private func state(on: Bool = true, tree: Bool = true, layer: OverlayLayer = .behindWindows, shows: Bool = true) -> MenuState {
    MenuState(isEnabled: on, preset: .moderate, showsTreeAndSnowman: tree, layer: layer, canPlayShows: shows)
}

@Test func theDockMenuFollowsTheDesign() {
    let menu = AppMenu.make(for: .dock, state: state(), target: Target())
    #expect(menu.items.map(\.title) == ["Turn Snow Off", "", "Snow Intensity", "Snowman and Tree", "Layer", "", "Show Fireworks", "Show Sleigh", "", "Settings…"])
    #expect(menu.items[2].submenu?.items.map(\.state) == [.off, .on, .off, .off] && menu.items[3].state == .on)
    #expect(menu.items[4].submenu?.items.map(\.title) == ["Behind Windows", "Above Windows"] && menu.items[4].submenu?.items.map(\.state) == [.on, .off])
    #expect(menu.items[6].isEnabled && menu.items[7].isEnabled && !menu.autoenablesItems)
}
@Test func theMenuBarMenuEndsWithQuit() {
    let menu = AppMenu.make(for: .statusBar, state: state(on: false, tree: false, layer: .aboveWindows, shows: false), target: Target())
    #expect(menu.items.count == 12 && menu.items[0].title == "Turn Snow On" && menu.items[11].title == "Quit X-mas Time" && menu.items[10].isSeparatorItem)
    #expect(menu.items[3].state == .off && menu.items[4].submenu?.items.map(\.state) == [.off, .on] && !menu.items[6].isEnabled && !menu.items[7].isEnabled)
    #expect(menu.items[11].action == #selector(NSApplication.terminate(_:)) && menu.items[11].target == nil)
}
@Test func thePauseLineComesFirst() {
    var s = state(); s.pauseLine = AutopauseReason.lowPowerMode.menuTitle
    let menu = AppMenu.make(for: .dock, state: s, target: Target())
    #expect(menu.items[0].title == "Paused: Low Power Mode" && !menu.items[0].isEnabled && menu.items[1].isSeparatorItem)
    #expect(menu.items[2].title == "Turn Snow Off" && menu.items.count == 12)
}
@Test func everyReasonNamesItself() {
    let titles = AutopauseReason.allCases.map(\.menuTitle)
    #expect(Set(titles).count == AutopauseReason.allCases.count && titles.allSatisfy { $0.hasPrefix("Paused: ") })
}
@Test func everyItemReachesTheDelegate() throws {
    let t = TestDefaults(); defer { t.remove() }
    let settings = AppSettings(defaults: t.defaults), appState = AppState()
    let delegate = AppDelegate(appState: appState, settings: settings, makeOverlay: { OverlayController(device: nil, screens: { [] }, localTime: $0) })
    let menu = AppMenu.make(for: .dock, state: delegate.menuState, target: delegate)
    #expect(menu.items.allSatisfy { $0.isSeparatorItem || $0.submenu != nil || $0.target === delegate })
    delegate.toggleTreeAndSnowman(menu.items[3]); #expect(!settings.showsTreeAndSnowman)
    delegate.chooseLayer(try #require(menu.items[4].submenu?.items[1])); #expect(settings.layer == .aboveWindows)
    #expect(menu.items[9].action == #selector(AppDelegate.showSettings(_:)))
    delegate.toggleSnow(menu.items[0]); #expect(!appState.isEnabled)
}
@Test func everyMenuItemSendsToItsTarget() throws {
    let dummy = Target()
    let menus = [AppMenu.make(for: .statusBar, state: state(), target: dummy), AppMenu.make(for: .dock, state: state(), target: dummy),
                 MainMenu.make(target: dummy)]
    var checked = 0
    func visit(_ menu: NSMenu) throws {
        try menu.items.forEach { item in
            if let submenu = item.submenu { try visit(submenu); return }
            guard let action = item.action, item.target != nil || !isResponderChainAction(action) else { return }
            #expect(item.target === dummy)
            #expect(dummy.responds(to: action))
            checked += 1
        }
    }
    func isResponderChainAction(_ action: Selector) -> Bool {
        [#selector(NSApplication.terminate(_:)), #selector(NSApplication.hide(_:)), #selector(NSApplication.hideOtherApplications(_:)),
         #selector(NSApplication.unhideAllApplications(_:)), #selector(NSWindow.performMiniaturize(_:)), #selector(NSWindow.performClose(_:))]
            .contains(action)
    }
    try menus.forEach(visit)
    #expect(checked > 10)
    #expect(OverlayLayer.allCases == [.behindWindows, .aboveWindows])
}
@Test func relaunchingSwitchesOnOrOpensSettings() {
    #expect(ReopenRule.action(source: .dock, isEnabled: true) == .toggle && ReopenRule.action(source: .dock, isEnabled: false) == .toggle)
    #expect(ReopenRule.action(source: .other, isEnabled: false) == .switchOn && ReopenRule.action(source: .other, isEnabled: true) == .openSettings)
    let t = TestDefaults(); defer { t.remove() }
    let appState = AppState()
    let delegate = AppDelegate(appState: appState, settings: AppSettings(defaults: t.defaults), makeOverlay: { OverlayController(device: nil, screens: { [] }, localTime: $0) },
                               reopenSource: { .other })
    appState.setEnabled(false)
    _ = delegate.applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: false)
    #expect(appState.isEnabled)
    _ = delegate.applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: false)
    #expect(appState.isEnabled && delegate.settingsWindow.window?.isVisible == true)
    delegate.settingsWindow.close()
}
