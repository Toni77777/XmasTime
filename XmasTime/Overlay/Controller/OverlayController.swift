import AppKit
import Metal
import MetalKit
import QuartzCore

/// Keeps one overlay window per screen, runs the reveal after switch-on and while a lifted show plays, hides the
/// snow during an autopause, lets a screen that shows a full-screen app rest, halves the frame rate when the Mac runs
/// hot, and calms the scene under Reduce Motion.
final class OverlayController {
    private(set) var windows: [UInt32: OverlayWindow] = [:]
    private(set) var isRenderingAvailable: Bool
    /// The screen that shows the tree, the snowman and the sign: the one `sceneScreenID` names while it is connected,
    /// otherwise the first one `screens()` returns, which AppKit lists with the menu bar first. Nil without screens.
    private(set) var characterDisplayID: UInt32?
    /// The display ID of the screen chosen for the scene; nil is the main screen. A change moves the scene at once.
    var sceneScreenID: UInt32? {
        didSet {
            guard sceneScreenID != oldValue else { return }
            refresh()
        }
    }
    /// Where the overlay stays once a reveal is over. A change applies at once, unless a reveal still holds the overlay
    /// above windows; the figures fade under the pointer exactly while it is `.aboveWindows`.
    var chosenLayer: OverlayLayer = .behindWindows {
        didSet {
            guard chosenLayer != oldValue else { return }
            let before = Self.viewOptions(options, layer: oldValue, reducesMotion: reducesMotion)
            if viewOptions != before { views.forEach { $0.options = viewOptions } }
            applyLayer(revealLayer(now: clock()))
        }
    }
    /// The chosen snow; the views snow with it unless `reducesMotion`.
    var parameters: SnowParameters = .moderate {
        didSet {
            guard parameters != oldValue else { return }
            views.forEach { $0.parameters = viewParameters }
        }
    }
    /// Whether the system asks for reduced motion: every view snows with `SnowParameters.calm` while `parameters` keeps
    /// the chosen snow for afterwards, and the views' scene options follow it. A change applies at once;
    /// turning it on ends a running sleigh, fireworks or star flare and, as an autopause does, a reveal or a lift.
    var reducesMotion = false {
        didSet {
            guard reducesMotion != oldValue else { return }
            let before = Self.viewOptions(options, layer: chosenLayer, reducesMotion: oldValue)
            if viewOptions != before { views.forEach { $0.options = viewOptions } }
            views.forEach { $0.parameters = viewParameters }
            if reducesMotion { endReveal() }
        }
    }
    /// A system condition that hides the snow while it is switched on; nil lets it run. Only a change between nil and
    /// a reason acts: a reason ends a reveal or a lift at once, in the chosen layer, and hides and pauses every view
    /// with its clock frozen; nil shows them again as they stopped, with no reveal.
    var autopause: AutopauseReason? {
        didSet {
            defer { reportPauseChange() }
            guard (autopause == nil) != (oldValue == nil), isEnabled else { return }
            if autopause == nil {
                windows.keys.forEach(show)
                checkSpaces()
            } else {
                endReveal()
                windows.keys.forEach(hide)
            }
        }
    }
    /// The screens that show a full-screen app's Space rather than their window's, read on every Space change: their
    /// views run at `FrameRate.resting` and their windows stay ordered in. Empty while the snow is hidden; a window that
    /// is not visible never rests.
    private(set) var restingDisplayIDs: Set<UInt32> = []
    /// How hot the Mac runs. From serious heat every view that does not rest runs at half the base frame rate; a change
    /// applies at once.
    var thermal: ThermalLevel = .nominal {
        didSet {
            guard thermal != oldValue else { return }
            applyFrameRates()
        }
    }
    /// Called after every actual change of `pauseReason`.
    var onPauseChange: (() -> Void)?
    /// The `pauseReason` as `onPauseChange` last reported it.
    private var reportedPauseReason: AutopauseReason?
    /// How many times a changed reveal layer was written to the windows.
    private(set) var revealApplications = 0
    /// What the scene of every screen shows and follows; reaches the views at once, also while the snow is off, with
    /// the controller's own flags (see `viewOptions`).
    var options: SceneOptions {
        didSet {
            let before = Self.viewOptions(oldValue, layer: chosenLayer, reducesMotion: reducesMotion)
            if viewOptions != before { views.forEach { $0.options = viewOptions } }
        }
    }
    /// The time the countdown and the scene's schedule read.
    private let localTime: LocalTime

    /// Built once and shared by every view's renderer; nil when rendering is not available.
    private let pipelines: RenderPipelines?
    private let screens: () -> [ScreenGeometry]
    private let clock: () -> TimeInterval
    private let launchSeed: UInt64
    private var geometries: [UInt32: ScreenGeometry] = [:]
    private(set) var isEnabled = false
    /// When the current reveal started (at switch-on or by a lifted show) and how long it holds above windows.
    private var timeline = RevealTimeline()
    private var disabledAt: TimeInterval?
    private var appliedLayer: OverlayLayer?
    private let revealTicker: RepeatingTask
    /// The frames per second of a screen that does not rest.
    private let baseFrameRate: Int
    private let workspaceCenter: NotificationCenter
    /// Whether the screen with this display ID shows the Space of this window.
    private let isOnActiveSpace: (_ displayID: UInt32, _ window: NSWindow) -> Bool
    private var screenFollowing: Task<Void, Never>?
    private var spaceFollowing: Task<Void, Never>?

    init(device: MTLDevice? = MTLCreateSystemDefaultDevice(),
         screens: @escaping () -> [ScreenGeometry] = { NSScreen.screens.map { ScreenGeometry(screen: $0) } },
         clock: @escaping () -> TimeInterval = { CACurrentMediaTime() },
         launchSeed: UInt64 = .random(in: .min ... .max),
         options: SceneOptions = SceneOptions(), localTime: LocalTime = LocalTime(),
         revealTicker: RepeatingTask = RepeatingTask(every: .seconds(1) / 30),
         baseFrameRate: Int = FrameRate.base(from: .standard),
         workspaceCenter: NotificationCenter = NSWorkspace.shared.notificationCenter,
         isOnActiveSpace: @escaping (_ displayID: UInt32, _ window: NSWindow) -> Bool = { _, window in
             SpaceCheck.standard.showsOnCurrentSpace(window)
         }) {
        pipelines = RenderPipelines(device: device)
        self.screens = screens
        self.clock = clock
        self.launchSeed = launchSeed
        self.options = options
        self.localTime = localTime
        self.revealTicker = revealTicker
        self.baseFrameRate = baseFrameRate
        self.workspaceCenter = workspaceCenter
        self.isOnActiveSpace = isOnActiveSpace
        isRenderingAvailable = pipelines != nil
    }

    isolated deinit {
        screenFollowing?.cancel()
        spaceFollowing?.cancel()
        windows.values.forEach { $0.orderOut(nil) }
    }

    private var views: [SnowView] {
        windows.values.compactMap(\.snowView)
    }

    /// `options` with the controller's own flags: fading under the pointer exactly while the chosen layer is above
    /// windows, and the system's Reduce Motion.
    private static func viewOptions(_ options: SceneOptions, layer: OverlayLayer, reducesMotion: Bool) -> SceneOptions {
        var options = options
        options.fadesUnderPointer = layer == .aboveWindows
        options.reducesMotion = reducesMotion
        return options
    }

    private var viewOptions: SceneOptions {
        Self.viewOptions(options, layer: chosenLayer, reducesMotion: reducesMotion)
    }

    /// What every view snows with: the chosen `parameters`, or `SnowParameters.calm` while `reducesMotion`.
    private var viewParameters: SnowParameters {
        reducesMotion ? .calm : parameters
    }

    /// Whether the reveal is being stepped now.
    var isRevealTicking: Bool { revealTicker.isRunning }

    /// Starts following screen and Space changes. Calling it again has no effect.
    func start() {
        guard screenFollowing == nil else { return }
        screenFollowing = NotificationCenter.default.follow(NSApplication.didChangeScreenParametersNotification) { [weak self] _ in
            guard let self else { return }
            refresh()
        }
        spaceFollowing = workspaceCenter.follow(NSWorkspace.activeSpaceDidChangeNotification) { [weak self] _ in
            guard let self else { return }
            checkSpaces()
        }
    }

    /// Shows and runs the overlay with a fresh reveal, or hides it. During an autopause, switching on settles the scene
    /// and moves the windows to the chosen layer but shows nothing; the end of the autopause shows them, with no
    /// reveal. `now` is on the reveal's clock; nil reads it.
    func setEnabled(_ enabled: Bool, now: TimeInterval? = nil) {
        defer { reportPauseChange() }
        let now = now ?? clock()
        let wasEnabled = isEnabled
        isEnabled = enabled
        if enabled {
            // Settled first, so the frame each window shows first already holds the drift of the time off.
            if let disabledAt {
                let secondsOff = Float(max(0, now - disabledAt))
                views.forEach { $0.settleScene(seconds: secondsOff) }
                self.disabledAt = nil
            }
            if autopause == nil { timeline.restart(at: now) } else { timeline.end(at: now) }
            appliedLayer = nil
            refresh(now: now)
            guard autopause == nil else { return }
            windows.keys.forEach(show)
            checkSpaces()
            startRevealTicking()
        } else {
            revealTicker.stop()
            if wasEnabled { disabledAt = now }
            windows.keys.forEach(hide)
        }
    }

    /// Starts `show` on the screen that shows the characters; ignored while switched off or paused, also while every
    /// screen rests. The view refuses the sleigh, the fireworks and the star flare while `reducesMotion`. With `lift`,
    /// a show the view took holds the overlay above windows for as long as it lasts, so the show is seen even when
    /// windows cover the desktop; a refused show lifts nothing. `now` is on the reveal's clock; nil reads it. True when
    /// the view took the show.
    @discardableResult
    func play(_ show: SceneEvents.Show, lift: Bool = false, now: TimeInterval? = nil) -> Bool {
        guard isEnabled, pauseReason == nil, let id = characterDisplayID, let view = windows[id]?.snowView,
              view.play(show) else { return false }
        if lift {
            let now = now ?? clock()
            timeline.hold(for: show.duration, from: now)
            applyLayer(revealLayer(now: now))
            startRevealTicking()
        }
        return true
    }

    func isRendering(displayID: UInt32) -> Bool {
        windows[displayID]?.snowView?.isRunning ?? false
    }

    /// Creates, closes, moves and resizes windows to match the screens, then applies the reveal layer and reads which
    /// screens rest. A new window is shown only while the snow is switched on and not paused, once its view knows
    /// whether it shows the characters. `now` is on the reveal's clock; nil reads it.
    func refresh(now: TimeInterval? = nil) {
        guard let pipelines else { return }
        let now = now ?? clock()
        let current = screens()
        let changes = OverlayPlan.changes(existing: geometries, current: current)
        changes.remove.forEach { id in
            windows[id]?.snowView?.isRunning = false
            windows[id]?.close()
            windows[id] = nil
            geometries[id] = nil
        }
        changes.update.forEach { geometry in
            windows[geometry.displayID]?.setFrame(geometry.overlayFrame, display: true)
            windows[geometry.displayID]?.snowView?.update(geometry: geometry)
            geometries[geometry.displayID] = geometry
        }
        views.forEach { view in
            if view.screenCount != current.count { view.screenCount = current.count }
        }
        let layer = revealLayer(now: now)
        changes.add.forEach { geometry in
            let id = geometry.displayID
            let window = makeWindow(for: geometry, screenCount: current.count, pipelines: pipelines)
            window.apply(layer)
            windows[id] = window
            geometries[id] = geometry
        }
        let chosen = current.first { $0.displayID == sceneScreenID }
        characterDisplayID = (chosen ?? current.first)?.displayID
        windows.forEach { id, window in
            window.snowView?.showsCharacters = id == characterDisplayID
        }
        if isEnabled, autopause == nil { changes.add.forEach { show($0.displayID) } }
        updateReveal(now: now)
        checkSpaces()
    }

    /// Each view gets its own renderer, whose instance buffers cover only that view's frames in flight.
    private func makeWindow(for geometry: ScreenGeometry, screenCount: Int, pipelines: RenderPipelines) -> OverlayWindow {
        let view = SnowView(geometry: geometry, renderer: SnowRenderer(pipelines: pipelines),
                            seed: UInt64(geometry.displayID) ^ launchSeed, parameters: viewParameters,
                            screenCount: screenCount, options: viewOptions, calendar: localTime.calendar,
                            wallClock: { [localTime] in localTime.now }, frameRate: baseFrameRate)
        return OverlayWindow(geometry: geometry, contentView: view)
    }

    private func revealLayer(now: TimeInterval) -> OverlayLayer {
        timeline.layer(at: now, chosen: chosenLayer)
    }

    /// Moves every window to `layer` unless it is the layer written last.
    private func applyLayer(_ layer: OverlayLayer) {
        guard layer != appliedLayer else { return }
        windows.values.forEach { $0.apply(layer) }
        appliedLayer = layer
        revealApplications += 1
    }

    private func startRevealTicking() {
        guard isRenderingAvailable else { return }
        revealTicker.start { [weak self] in
            guard let self else { return }
            updateReveal(now: clock())
        }
    }

    /// Ends a reveal or a lift at once: the windows go to the chosen layer and the ticking stops.
    private func endReveal() {
        revealTicker.stop()
        let now = clock()
        timeline.end(at: now)
        applyLayer(revealLayer(now: now))
    }

    /// Applies the reveal layer at `now` and stops the ticking once the reveal is over.
    private func updateReveal(now: TimeInterval) {
        applyLayer(revealLayer(now: now))
        if timeline.isOver(at: now) { revealTicker.stop() }
    }
}

/// How the windows are shown and hidden, why switched-on snow is not shown, and which screens rest.
extension OverlayController {
    /// Why switched-on snow is not shown, or nil; always nil while switched off. Without an autopause, `.fullScreen`
    /// while there are windows and every screen rests.
    var pauseReason: AutopauseReason? {
        guard isEnabled else { return nil }
        if let autopause { return autopause }
        return !windows.isEmpty && windows.keys.allSatisfy(restingDisplayIDs.contains) ? .fullScreen : nil
    }

    private func show(_ displayID: UInt32) {
        windows[displayID]?.showSnow()
    }

    private func hide(_ displayID: UInt32) {
        guard let window = windows[displayID] else { return }
        window.hideSnow()
        checkSpaces()
    }

    /// Reads which screens rest: those whose shown window is not on the Space in front there, because a full-screen
    /// app's Space is. A resting view keeps running at `FrameRate.resting` and its window stays ordered in, so neither
    /// resting nor leaving it needs a show. A window not yet shown never rests, and while the snow is hidden (off or
    /// autopaused) none does, without a read.
    private func checkSpaces() {
        defer { reportPauseChange() }
        guard isEnabled, autopause == nil else {
            restingDisplayIDs = []
            return
        }
        restingDisplayIDs = Set(windows.filter { id, window in window.isVisible && !isOnActiveSpace(id, window) }.keys)
        applyFrameRates()
    }

    /// Gives every view the frame rate its screen and the heat ask for, writing only where it differs; the only place
    /// the controller sets `preferredFramesPerSecond`.
    private func applyFrameRates() {
        windows.forEach { id, window in
            let rate = FrameRate.preferred(base: baseFrameRate, thermal: thermal, resting: restingDisplayIDs.contains(id))
            if let view = window.snowView, view.preferredFramesPerSecond != rate { view.preferredFramesPerSecond = rate }
        }
    }

    /// Calls `onPauseChange` when `pauseReason` differs from the value it last reported. The entries that can change
    /// the reason end here: `autopause`, `setEnabled` and `checkSpaces`, with which `refresh` and every Space change
    /// end. An autopause needs no window, so a controller without screens reports it too.
    private func reportPauseChange() {
        let reason = pauseReason
        guard reason != reportedPauseReason else { return }
        reportedPauseReason = reason
        onPauseChange?()
    }
}
