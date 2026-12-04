import AppKit

/// Connects the app state, the settings, the Dock icon, the menu bar icon, the overlay windows and the melodies.
final class AppDelegate: NSObject, NSApplicationDelegate {
    let appState: AppState
    let settings: AppSettings
    /// The one local time the overlay, the menu bar and the melodies read.
    let localTime: LocalTime
    private let makeOverlay: (LocalTime) -> OverlayController
    private let launchMemory: LaunchMemory
    private let applyDockIcon: (DockLook) -> Void
    private let reopenSource: () -> ReopenSource
    private let makeHotKey: (@escaping () -> Void) -> GlobalHotKey
    private let makeMonitor: () -> SystemMonitor
    private let makeMelodyPlayer: () -> MelodyPlayer
    let launchAtLogin: LaunchAtLogin
    private(set) var overlay: OverlayController?
    /// Follows the state of the Mac that pauses the snow; made by `launch()`.
    private(set) var monitor: SystemMonitor?
    /// The volume, the hourly melody and the Play button's; made by `launch()`.
    private(set) var melodies: MelodyController?
    private var statusItem: StatusItemController?
    private var hotKey: GlobalHotKey?
    /// Made on first use and kept when closed, so it opens again on the tab it was left on.
    private(set) lazy var settingsWindow = SettingsWindowController(
        settings: settings, appState: appState,
        actions: SettingsActions(showFireworks: { [weak self] in self?.showFireworks(nil) },
                                 showSleigh: { [weak self] in self?.showSleigh(nil) },
                                 playMelody: { [weak self] in self?.playMelody() }),
        launchAtLogin: launchAtLogin)

    init(appState: AppState, settings: AppSettings, localTime: LocalTime = LocalTime(),
         makeOverlay: @escaping (LocalTime) -> OverlayController,
         launchMemory: LaunchMemory = LaunchMemory(defaults: .standard),
         applyDockIcon: @escaping (DockLook) -> Void = { DockIcon.apply($0) },
         reopenSource: @escaping () -> ReopenSource = { ReopenSource.current() },
         makeHotKey: @escaping (@escaping () -> Void) -> GlobalHotKey = { GlobalHotKey(onPress: $0) },
         loginItem: LoginItemService = MainAppLoginItem(),
         makeMonitor: @escaping () -> SystemMonitor = { SystemMonitor() },
         makeMelodyPlayer: @escaping () -> MelodyPlayer = { MelodyPlayer(output: EngineOutput()) }) {
        self.appState = appState
        self.settings = settings
        self.localTime = localTime
        self.makeOverlay = makeOverlay
        self.launchMemory = launchMemory
        self.applyDockIcon = applyDockIcon
        self.reopenSource = reopenSource
        self.makeHotKey = makeHotKey
        self.makeMonitor = makeMonitor
        self.makeMelodyPlayer = makeMelodyPlayer
        launchAtLogin = LaunchAtLogin(service: loginItem)
        super.init()
    }

    /// The app's delegate, with the real settings and overlay; made by `XmasTimeMain`.
    override convenience init() {
        self.init(appState: AppState(), settings: AppSettings(defaults: .standard), makeOverlay: { OverlayController(localTime: $0) })
    }

    /// The Dock icon shows the enabled look only when snow can actually be drawn.
    var dockIconShowsEnabled: Bool {
        appState.isEnabled && appState.isRenderingAvailable
    }

    /// What the Dock icon shows now: the enabled look as `dockIconShowsEnabled` decides, with the pause badge while
    /// that snow is paused.
    var dockLook: DockLook {
        DockLook(enabled: dockIconShowsEnabled, paused: dockIconShowsEnabled && appState.pauseReason != nil)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Tests drive the overlay directly; the host app must not show its own.
        guard !AppEnvironment.isRunningTests else { return }
        launch()
    }

    /// Stops a phrase and waits until the engine has stopped, so it ends in order rather than with the process exit.
    func applicationWillTerminate(_ notification: Notification) {
        melodies?.stopAndWait()
    }

    /// Everything `applicationDidFinishLaunching` does outside tests; tests call it directly.
    func launch() {
        let overlay = makeOverlay(localTime)
        self.overlay = overlay
        overlay.start()
        // Made before the conditions and the settings are first applied, so a switch saved on starts the hourly check.
        melodies = MelodyController(player: makeMelodyPlayer(), localTime: localTime)
        // Set before the conditions are first applied, so the first pause already reaches the Dock icon and the menus.
        overlay.onPauseChange = { [weak self, weak overlay] in
            self?.appState.pauseReason = overlay?.pauseReason
            self?.applyDockLook()
            self?.applyMelody()
        }
        // Followed before the settings are applied, so the overlay knows the conditions before it is first switched on.
        let monitor = makeMonitor()
        self.monitor = monitor
        monitor.onChange = { [weak self] in self?.applyConditions() }
        monitor.start()
        appState.isRenderingAvailable = overlay.isRenderingAvailable
        appState.onEnabledChange = { [weak self, weak overlay] enabled in
            overlay?.setEnabled(enabled)
            self?.applyDockLook()
            self?.statusItem?.refresh()
            self?.applyMelody()
        }
        // The shortcut does what a click on the Dock icon does.
        hotKey = makeHotKey { [weak self] in self?.appState.toggle() }
        launchAtLogin.refresh()
        settings.onChange = { [weak self] in self?.applySettings() }
        applySettings()
        overlay.setEnabled(appState.isEnabled)
        applyDockLook()
        LaunchShows.play(memory: launchMemory, now: localTime.now,
                         holiday: settings.holiday, calendar: localTime.calendar) { overlay.play($0) }
    }

    private func applySettings() {
        overlay?.parameters = settings.preset.parameters
        overlay?.options = settings.sceneOptions
        overlay?.chosenLayer = settings.layer
        overlay?.sceneScreenID = settings.sceneScreen == 0 ? nil : settings.sceneScreen
        monitor?.watchesBattery = settings.pausesOnBattery
        applyConditions()
        applyStatusItem()
        hotKey?.isEnabled = settings.usesHotKey
        appState.hotKeyStatus = hotKey?.status ?? .off
        applyMelody()
    }

    /// Hides the snow while a condition of the Mac, under the user's pause switches, calls for it, tells the overlay
    /// how hot the Mac runs, and hands Reduce Motion to the overlay and to the menus.
    private func applyConditions() {
        guard let monitor else { return }
        overlay?.thermal = monitor.conditions.thermal
        overlay?.reducesMotion = monitor.conditions.reducesMotion
        appState.reducesMotion = monitor.conditions.reducesMotion
        let rules = AutopauseRules(pausesInLowPowerMode: settings.pausesInLowPowerMode, pausesOnBattery: settings.pausesOnBattery)
        overlay?.autopause = rules.reason(for: monitor.conditions)
    }

    private func applyMelody() {
        melodies?.apply(volume: settings.melodyVolume, switchedOn: settings.hourlyMelody,
                        snowShown: appState.isEnabled && appState.pauseReason == nil)
    }

    /// Plays the next hour's melody, then the following ones on later presses. Nothing before `launch()`.
    func playMelody() {
        melodies?.playNext()
    }

    /// The menu bar item exists only while the icon is switched on; releasing it takes it out of the menu bar.
    private func applyStatusItem() {
        guard settings.showsMenuBarIcon else {
            statusItem = nil
            return
        }
        if statusItem == nil {
            statusItem = StatusItemController(
                content: { [weak self] in self?.statusContent ?? StatusContent(dayCount: "", isDimmed: true) },
                makeMenu: { [weak self] in
                    self.map { AppMenu.make(for: .statusBar, state: $0.menuState, target: $0) } ?? NSMenu()
                })
        }
        statusItem?.refresh()
    }

    var hasStatusItem: Bool { statusItem != nil }

    /// The text beside the menu bar icon; empty without an item.
    var statusTitle: String { statusItem?.title ?? "" }

    private func applyDockLook() {
        applyDockIcon(dockLook)
    }

    /// The day count next to the icon while it is switched on, and the greyed look while no snow is shown; without an overlay, no count and
    /// greyed.
    private var statusContent: StatusContent {
        guard overlay != nil else { return StatusContent(dayCount: "", isDimmed: true) }
        let countdown = Countdown(now: localTime.now, holiday: settings.holiday, calendar: localTime.calendar)
        let dayCount = settings.showsMenuBarDays ? SignText.dayCount(for: countdown) : ""
        return StatusContent(dayCount: dayCount, isDimmed: !dockIconShowsEnabled)
    }

    /// What the Dock menu and the menu bar menu show now.
    var menuState: MenuState {
        MenuState(isEnabled: appState.isEnabled, preset: settings.preset, showsTreeAndSnowman: settings.showsTreeAndSnowman,
                  layer: settings.layer, canPlayShows: appState.canPlayShows, pauseLine: appState.pauseReason?.menuTitle)
    }

    /// A click on the Dock icon switches the snow on or off instead of opening a window; opening the app again
    /// from elsewhere switches the snow on, or opens the settings window when it is on.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        switch ReopenRule.action(source: reopenSource(), isEnabled: appState.isEnabled) {
        case .toggle: appState.toggle()
        case .switchOn: appState.setEnabled(true)
        case .openSettings: showSettings(nil)
        }
        return false
    }

    /// Built fresh on every call so the check marks follow the current settings and the shows can be started
    /// only while the snow is on.
    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        AppMenu.make(for: .dock, state: menuState, target: self)
    }
}
