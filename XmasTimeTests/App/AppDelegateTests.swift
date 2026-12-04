import AppKit
import Metal
import Testing
@testable import XmasTime

@Test func dockClickTogglesAndDeclinesDefaultHandling() {
    let t = TestDefaults(); defer { t.remove() }
    let state = AppState()
    let delegate = AppDelegate(appState: state, settings: AppSettings(defaults: t.defaults), makeOverlay: { OverlayController(device: nil, screens: { [] }, localTime: $0) })
    let handled = delegate.applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: true)
    #expect(handled == false && state.isEnabled == false)
    _ = delegate.applicationShouldHandleReopen(NSApplication.shared, hasVisibleWindows: false)
    #expect(state.isEnabled)
}

@Test func iconIsGreyWhenRenderingIsUnavailable() {
    let t = TestDefaults(); defer { t.remove() }
    let state = AppState()
    let delegate = AppDelegate(appState: state, settings: AppSettings(defaults: t.defaults), makeOverlay: { OverlayController(device: nil, screens: { [] }, localTime: $0) })
    #expect(delegate.dockIconShowsEnabled)
    state.isRenderingAvailable = false
    #expect(delegate.dockIconShowsEnabled == false)
}

@Test func dockMenuListsThePresetsWithTheCurrentOneChecked() throws {
    let t = TestDefaults(); defer { t.remove() }
    let state = AppState()
    let delegate = AppDelegate(appState: state, settings: AppSettings(defaults: t.defaults), makeOverlay: { OverlayController(device: nil, screens: { [] }, localTime: $0) })
    let menu = try #require(delegate.applicationDockMenu(NSApplication.shared))
    #expect(menu.items.map(\.title) == ["Turn Snow Off", "", "Snow Intensity", "Snowman and Tree", "Layer", "", "Show Fireworks", "Show Sleigh", "", "Settings…"])
    let items = try #require(menu.items[2].submenu?.items)
    #expect(items.map(\.title) == ["Light", "Moderate", "Heavy", "Blizzard"])
    #expect(items.map(\.state) == [.off, .on, .off, .off])
    delegate.choosePreset(items[3])
    #expect(delegate.settings.preset == .blizzard)
    let again = try #require(delegate.applicationDockMenu(NSApplication.shared)?.items[2].submenu?.items)
    #expect(again.map(\.state) == [.off, .off, .off, .on])
    #expect(menu.items[6].isEnabled && menu.items[7].isEnabled)
    state.toggle()
    let off = try #require(delegate.applicationDockMenu(NSApplication.shared))
    #expect(!off.items[6].isEnabled && !off.items[7].isEnabled)
}

@Test func choosingAnItemWithoutAValidPresetChangesNothing() {
    let t = TestDefaults(); defer { t.remove() }
    let state = AppState()
    let delegate = AppDelegate(appState: state, settings: AppSettings(defaults: t.defaults), makeOverlay: { OverlayController(device: nil, screens: { [] }, localTime: $0) })
    let item = NSMenuItem(title: "x", action: nil, keyEquivalent: "")
    delegate.choosePreset(item)
    item.representedObject = "nonsense"
    delegate.choosePreset(item)
    #expect(delegate.settings.preset == .moderate)
}

@Test func launchAppliesTheSavedPresetAndFollowsChanges() {
    let t = TestDefaults(); defer { t.remove() }
    let settings = AppSettings(defaults: t.defaults); settings.preset = .blizzard
    var looks: [DockLook] = []
    let delegate = AppDelegate(appState: AppState(), settings: settings, makeOverlay: { OverlayController(device: nil, screens: { [] }, localTime: $0) },
                               launchMemory: LaunchMemory(defaults: t.defaults), applyDockIcon: { looks.append($0) }, makeHotKey: FakeRegistrar().makeHotKey,
                               makeMonitor: { quietMonitor() })
    delegate.launch()
    #expect(delegate.overlay?.parameters == .blizzard && looks.last == DockLook(enabled: false, paused: false))   // no device: grey
    settings.preset = .light
    #expect(delegate.overlay?.parameters == .light)
}

@Test func sceneSettingsReachTheOverlay() {
    let t = TestDefaults(); defer { t.remove() }
    let settings = AppSettings(defaults: t.defaults); settings.showsSign = false
    let delegate = AppDelegate(appState: AppState(), settings: settings, makeOverlay: { OverlayController(device: nil, screens: { [] }, localTime: $0) },
                               launchMemory: LaunchMemory(defaults: t.defaults), applyDockIcon: { _ in }, makeHotKey: FakeRegistrar().makeHotKey,
                               makeMonitor: { quietMonitor() })
    delegate.launch()
    #expect(delegate.overlay?.options.showsSign == false)
    settings.lightPalette = .candy; settings.holiday = .newYear
    #expect(delegate.overlay?.options.lights.palette == .candy && delegate.overlay?.options.holiday == .newYear)
    settings.corner = .left; settings.sceneScreen = 2
    #expect(delegate.overlay?.options.corner == .left && delegate.overlay?.sceneScreenID == 2)
    settings.sceneScreen = 0
    #expect(delegate.overlay?.sceneScreenID == nil)                     // 0 is the main screen
    settings.layer = .aboveWindows
    #expect(delegate.overlay?.chosenLayer == .aboveWindows)
}

@Test func theOverlayGetsTheDelegatesLocalTime() {
    let t = TestDefaults(); defer { t.remove() }
    var received: LocalTime?
    let delegate = AppDelegate(appState: AppState(), settings: AppSettings(defaults: t.defaults),
                               localTime: LocalTime(wallClock: WallClock(offset: 7200)),
                               makeOverlay: { received = $0; return OverlayController(device: nil, screens: { [] }, localTime: $0) },
                               launchMemory: LaunchMemory(defaults: t.defaults), applyDockIcon: { _ in }, makeHotKey: FakeRegistrar().makeHotKey,
                               makeMonitor: { quietMonitor() })
    delegate.launch()
    #expect(received?.wallClock.offset == 7200)
}

@Test func theMenuBarIconAndItsCountFollowTheSettings() {
    let t = TestDefaults(); defer { t.remove() }
    let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
    let clock = WallClock(offset: f.date(from: "2026-12-03T12:00:00")!.timeIntervalSince(Date()))
    let settings = AppSettings(defaults: t.defaults)
    let delegate = AppDelegate(appState: AppState(), settings: settings, localTime: LocalTime(wallClock: clock),
                               makeOverlay: { OverlayController(device: nil, screens: { [] }, localTime: $0) },
                               launchMemory: LaunchMemory(defaults: t.defaults), applyDockIcon: { _ in }, makeHotKey: FakeRegistrar().makeHotKey,
                               makeMonitor: { quietMonitor() })
    delegate.launch()
    defer { settings.showsMenuBarIcon = false }
    #expect(delegate.hasStatusItem && delegate.statusTitle == " 22")
    settings.showsMenuBarDays = false; #expect(delegate.statusTitle == "")
    settings.showsMenuBarDays = true; settings.holiday = .newYear; #expect(delegate.statusTitle == " 29")
    settings.showsMenuBarIcon = false; #expect(!delegate.hasStatusItem && delegate.statusTitle == "")
    settings.showsMenuBarIcon = true; #expect(delegate.hasStatusItem)
}
@Test func theShortcutFollowsItsSwitchAndToggles() {
    let t = TestDefaults(); defer { t.remove() }
    let fake = FakeRegistrar(), appState = AppState(), settings = AppSettings(defaults: t.defaults)
    let delegate = AppDelegate(appState: appState, settings: settings, makeOverlay: { OverlayController(device: nil, screens: { [] }, localTime: $0) },
                               launchMemory: LaunchMemory(defaults: t.defaults), applyDockIcon: { _ in }, makeHotKey: fake.makeHotKey,
                               makeMonitor: { quietMonitor() })
    delegate.launch()
    #expect(appState.hotKeyStatus == .active)
    fake.press?(); #expect(!appState.isEnabled)
    settings.usesHotKey = false
    #expect(appState.hotKeyStatus == .off && fake.unregistrations == 1)
}
@Test func theSystemConditionsReachTheOverlay() {
    let t = TestDefaults(); defer { t.remove() }
    let r = FakeReadings(); r.lowPower = true; r.thermal = .serious
    let settings = AppSettings(defaults: t.defaults)
    let delegate = AppDelegate(appState: AppState(), settings: settings, makeOverlay: { OverlayController(device: nil, screens: { [] }, localTime: $0) },
                               launchMemory: LaunchMemory(defaults: t.defaults), applyDockIcon: { _ in }, makeHotKey: FakeRegistrar().makeHotKey,
                               makeMonitor: { quietMonitor(r) })
    delegate.launch()
    #expect(delegate.overlay?.autopause == .lowPowerMode && delegate.monitor?.watchesBattery == false && delegate.overlay?.thermal == .serious)
    settings.pausesInLowPowerMode = false
    #expect(delegate.overlay?.autopause == nil)
    r.battery = true; settings.pausesOnBattery = true
    #expect(delegate.monitor?.watchesBattery == true && delegate.overlay?.autopause == .battery)
}
@Test func aConditionChangingAfterLaunchPausesTheSnow() async {
    let t = TestDefaults(); defer { t.remove() }
    let r = FakeReadings(), center = NotificationCenter(), appState = AppState()
    let delegate = AppDelegate(appState: appState, settings: AppSettings(defaults: t.defaults), makeOverlay: { OverlayController(device: nil, screens: { [] }, localTime: $0) },
                               launchMemory: LaunchMemory(defaults: t.defaults), applyDockIcon: { _ in }, makeHotKey: FakeRegistrar().makeHotKey,
                               makeMonitor: { quietMonitor(r, center: center) })
    delegate.launch()
    #expect(delegate.overlay?.pauseReason == nil && appState.pauseReason == nil)
    r.lowPower = true; center.post(name: .NSProcessInfoPowerStateDidChange, object: nil)
    await eventually { delegate.overlay?.pauseReason != nil }
    #expect(delegate.overlay?.pauseReason == .lowPowerMode && appState.pauseReason == .lowPowerMode)
}
/// A launched delegate whose melodies go to `out`, with no screens, no Metal device, a fake shortcut and login item, and a
/// monitor that reads only `readings`.
private func melodyDelegate(_ t: TestDefaults, _ out: FakeOutput, readings: FakeReadings = FakeReadings(),
                            center: NotificationCenter = NotificationCenter()) -> (AppDelegate, AppState, AppSettings) {
    let appState = AppState(), settings = AppSettings(defaults: t.defaults)
    let delegate = AppDelegate(appState: appState, settings: settings, makeOverlay: { OverlayController(device: nil, screens: { [] }, localTime: $0) },
                               launchMemory: LaunchMemory(defaults: t.defaults), applyDockIcon: { _ in }, makeHotKey: FakeRegistrar().makeHotKey,
                               loginItem: FakeLoginItem(), makeMonitor: { quietMonitor(readings, center: center) }, makeMelodyPlayer: { quickPlayer(out) })
    delegate.launch(); appState.setEnabled(true)
    return (delegate, appState, settings)
}
@Test func aSavedSwitchAndVolumeApplyRightAfterLaunch() {
    let t = TestDefaults(); defer { t.remove() }
    t.defaults.set(true, forKey: "hourlyMelody"); t.defaults.set(0.3, forKey: "melodyVolume")
    let (delegate, _, _) = melodyDelegate(t, FakeOutput())
    #expect(delegate.melodies?.hourly.isActive == true && delegate.melodies?.player.volume == 0.3)
}
@Test func theHourlyMelodyFollowsTheSwitchTheSnowAndThePause() async {
    let t = TestDefaults(); defer { t.remove() }
    let r = FakeReadings(), center = NotificationCenter(), out = FakeOutput()
    let (delegate, appState, settings) = melodyDelegate(t, out, readings: r, center: center)
    #expect(delegate.melodies?.hourly.isActive == false)
    settings.hourlyMelody = true
    #expect(delegate.melodies?.hourly.isActive == true)
    appState.setEnabled(false)
    #expect(delegate.melodies?.hourly.isActive == false)
    appState.setEnabled(true)
    #expect(delegate.melodies?.hourly.isActive == true)
    r.lowPower = true; center.post(name: .NSProcessInfoPowerStateDidChange, object: nil)
    await eventually { delegate.melodies?.hourly.isActive == false }
    #expect(delegate.melodies?.hourly.isActive == false)
    r.lowPower = false; center.post(name: .NSProcessInfoPowerStateDidChange, object: nil)
    await eventually { delegate.melodies?.hourly.isActive == true }
    #expect(delegate.melodies?.hourly.isActive == true)
}
@Test func switchingOffOrPausingSilencesThePhrase() async {
    let t = TestDefaults(); defer { t.remove() }
    let r = FakeReadings(), center = NotificationCenter(), out = FakeOutput()
    let (delegate, appState, settings) = melodyDelegate(t, out, readings: r, center: center)
    delegate.playMelody(); await eventually { delegate.melodies?.player.isPlaying == true }
    settings.melodyVolume = 0.2                                             // a setting change alone keeps it playing
    #expect(delegate.melodies?.player.isPlaying == true && out.gains.last == Float(0.2 * 0.2))
    appState.setEnabled(false)
    #expect(delegate.melodies?.player.isPlaying == false)
    appState.setEnabled(true); delegate.playMelody(); await eventually { delegate.melodies?.player.isPlaying == true }
    #expect(delegate.melodies?.player.isPlaying == true)
    r.lowPower = true; center.post(name: .NSProcessInfoPowerStateDidChange, object: nil)
    await eventually { delegate.melodies?.player.isPlaying == false }
    #expect(delegate.melodies?.player.isPlaying == false)
}
@Test func turningTheHourlySwitchOffSilencesThePhrase() async {
    let t = TestDefaults(); defer { t.remove() }
    let out = FakeOutput()
    let (delegate, appState, settings) = melodyDelegate(t, out)
    settings.hourlyMelody = true
    delegate.playMelody(); await eventually { delegate.melodies?.player.isPlaying == true }
    #expect(delegate.melodies?.player.isPlaying == true)
    settings.hourlyMelody = false                                           // mid-phrase, with the snow shown
    #expect(delegate.melodies?.hourly.isActive == false && delegate.melodies?.player.isPlaying == false)
    appState.setEnabled(false); settings.hourlyMelody = true
    delegate.playMelody(); await eventually { delegate.melodies?.player.isPlaying == true }
    #expect(delegate.melodies?.player.isPlaying == true && delegate.melodies?.hourly.isActive == false)   // a preview plays with the snow off
    settings.hourlyMelody = false                                           // and stops with the switch too
    #expect(delegate.melodies?.player.isPlaying == false)
}
@Test func playMelodyStartsWithTheNextHourAndGoesOnInTurn() async {
    let t = TestDefaults(); defer { t.remove() }
    let out = FakeOutput()
    let (delegate, _, _) = melodyDelegate(t, out)
    let first = MelodyID.forHour(delegate.localTime.calendar.component(.hour, from: delegate.localTime.now) + 1)
    delegate.playMelody(); await eventually { out.played.count == 1 }
    delegate.playMelody(); await eventually { out.played.count == 2 }
    #expect(out.played == [countFor(first), countFor(first.next)] && delegate.melodies?.player.isPlaying == true)
}
@Suite(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) struct AppDelegateWithDevice {
    @Test func aPauseShowsOnTheDockAndInTheMenus() {
        let t = TestDefaults(); defer { t.remove() }
        let r = FakeReadings(); r.lowPower = true
        let settings = AppSettings(defaults: t.defaults), appState = AppState(); var looks: [DockLook] = []
        let delegate = AppDelegate(appState: appState, settings: settings, makeOverlay: { OverlayController(screens: { [] }, localTime: $0) },
                                   launchMemory: LaunchMemory(defaults: t.defaults), applyDockIcon: { looks.append($0) },
                                   makeHotKey: FakeRegistrar().makeHotKey, makeMonitor: { quietMonitor(r) })
        delegate.launch()
        #expect(looks.last == DockLook(enabled: true, paused: true) && delegate.menuState.pauseLine == "Paused: Low Power Mode" && !appState.canPlayShows)
        settings.pausesInLowPowerMode = false
        #expect(looks.last == DockLook(enabled: true, paused: false) && delegate.menuState.pauseLine == nil && appState.canPlayShows)
        appState.setEnabled(false)
    }
    /// With a device, so the shows are disabled by Reduce Motion alone and not by missing Metal.
    @Test func reduceMotionReachesTheOverlayAndTheMenus() throws {
        let t = TestDefaults(); defer { t.remove() }
        let r = FakeReadings(); r.reducesMotion = true
        let appState = AppState()
        let delegate = AppDelegate(appState: appState, settings: AppSettings(defaults: t.defaults), makeOverlay: { OverlayController(screens: { [] }, localTime: $0) },
                                   launchMemory: LaunchMemory(defaults: t.defaults), applyDockIcon: { _ in }, makeHotKey: FakeRegistrar().makeHotKey,
                                   makeMonitor: { quietMonitor(r) })
        delegate.launch()
        let menu = try #require(delegate.applicationDockMenu(NSApplication.shared))
        #expect(delegate.overlay?.reducesMotion == true && appState.reducesMotion && appState.isRenderingAvailable && !appState.canPlayShows)
        #expect(menu.items[6].title == "Show Fireworks" && !menu.items[6].isEnabled && !menu.items[7].isEnabled)
        appState.setEnabled(false)
    }
}
