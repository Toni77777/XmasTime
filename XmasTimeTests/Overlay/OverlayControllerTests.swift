import AppKit
import Metal
import Testing
@testable import XmasTime

private let a = ScreenGeometry(displayID: 1, frame: CGRect(x: 0, y: 0, width: 1512, height: 982), visibleFrame: CGRect(x: 0, y: 70, width: 1512, height: 875), scale: 2)
private let b = ScreenGeometry(displayID: 2, frame: CGRect(x: 1512, y: 0, width: 1920, height: 1080), visibleFrame: CGRect(x: 1512, y: 0, width: 1920, height: 1055), scale: 1)

@Test func noDeviceCreatesNoWindows() {
    let controller = OverlayController(device: nil, screens: { [a, b] })
    controller.setEnabled(true, now: 0); controller.refresh(now: 1)
    #expect(controller.windows.isEmpty && !controller.isRenderingAvailable)
    controller.setEnabled(false, now: 2)
}
@Test func withoutADeviceNothingTicks() {
    let controller = OverlayController(device: nil, screens: { [a] })
    controller.setEnabled(true, now: 0)
    #expect(!controller.isRevealTicking)
    controller.setEnabled(false, now: 1)
}

@Suite(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) struct OverlayControllerWithDevice {
    @Test func oneWindowPerScreen() {
        var screens = [a, b]
        let controller = OverlayController(screens: { screens })
        controller.setEnabled(true, now: 0)
        #expect(Set(controller.windows.keys) == [1, 2])
        screens = [a]; controller.refresh(now: 1)
        #expect(Set(controller.windows.keys) == [1])
        controller.setEnabled(false, now: 2)
    }
    @Test func refreshResizesAndAddsWindows() {
        let resized = ScreenGeometry(displayID: 1, frame: CGRect(x: 0, y: 0, width: 1800, height: 1169), visibleFrame: CGRect(x: 0, y: 0, width: 1800, height: 1169), scale: 2)
        var screens = [a]
        let controller = OverlayController(screens: { screens })
        controller.setEnabled(true, now: 0)
        screens = [resized, b]; controller.refresh(now: 1)
        #expect(controller.windows[1]?.frame == resized.overlayFrame)
        #expect(controller.windows[2]?.isVisible == true)
        #expect(controller.isRendering(displayID: 2))                       // a screen plugged in while on snows at once
        #expect(Set(controller.windows.keys) == [1, 2])
        controller.setEnabled(false, now: 2)
    }
    @Test func screenChangeNotificationRefreshes() async {
        var screens = [a]
        let controller = OverlayController(screens: { screens })
        controller.start()
        controller.setEnabled(true, now: 0)
        screens = [a, b]
        NotificationCenter.default.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
        var yields = 0
        while Set(controller.windows.keys) != [1, 2], yields < 100 {
            await Task.yield()
            yields += 1
        }
        #expect(Set(controller.windows.keys) == [1, 2])
        controller.setEnabled(false, now: 2)
    }
    @Test func disableHidesImmediately() {
        let controller = OverlayController(screens: { [a] })
        controller.setEnabled(true, now: 0); controller.setEnabled(false, now: 3)
        #expect(controller.windows.values.allSatisfy { !$0.isVisible })
    }
    @Test func enableRestartsReveal() {
        let controller = OverlayController(screens: { [a] })
        controller.setEnabled(true, now: 0); controller.refresh(now: 20)
        #expect(controller.windows[1]?.level == OverlayLayer.behindWindows.windowLevel)
        controller.setEnabled(false, now: 21); controller.setEnabled(true, now: 22); controller.refresh(now: 23)
        #expect(controller.windows[1]?.level == OverlayLayer.aboveWindows.windowLevel)
        controller.setEnabled(false, now: 24)
    }
    @Test func parametersReachEveryView() {
        let c = OverlayController(screens: { [a, b] }, launchSeed: 5)
        c.setEnabled(true, now: 0); c.parameters = .blizzard
        #expect(!c.windows.isEmpty && c.windows.values.allSatisfy { ($0.contentView as? SnowView)?.parameters == .blizzard })
        #expect(c.windows.values.allSatisfy { ($0.contentView as? SnowView)?.screenCount == 2 })
        c.setEnabled(false, now: 1)
    }
    @Test func launchSeedChangesThePattern() {
        let one = OverlayController(screens: { [a] }, launchSeed: 5), two = OverlayController(screens: { [a] }, launchSeed: 6)
        one.setEnabled(true, now: 0); two.setEnabled(true, now: 0)
        #expect((one.windows[1]?.contentView as? SnowView)?.seed != (two.windows[1]?.contentView as? SnowView)?.seed)
        one.setEnabled(false, now: 1); two.setEnabled(false, now: 1)
    }
    @Test func everyViewRunsExactlyWhileSwitchedOn() {
        let c = OverlayController(screens: { [a, b] }, launchSeed: 5, localTime: LocalTime(wallClock: halfPast()))
        func renderingIDs() -> Set<UInt32> { Set(c.windows.keys.filter { c.isRendering(displayID: $0) }) }
        c.setEnabled(true, now: 0); #expect(renderingIDs() == [1, 2])
        c.refresh(now: 20)                                                   // behind windows, which may cover it
        #expect(renderingIDs() == [1, 2])
        #expect(c.play(.sleigh, lift: true, now: 20))
        c.refresh(now: 60)                                                   // the lifted show's reveal is over
        #expect(!c.isRevealTicking && renderingIDs() == [1, 2])
        #expect(c.play(.fireworks(duration: SceneEvents.menuFireworks), lift: true, now: 60))
        c.setEnabled(false, now: 61); #expect(renderingIDs().isEmpty)
        c.setEnabled(true, now: 62); #expect(renderingIDs() == [1, 2])
        c.setEnabled(false, now: 63)
    }
    @Test func revealLayerIsWrittenOnlyWhenItChanges() {
        let c = OverlayController(screens: { [a] }, launchSeed: 5)
        c.setEnabled(true, now: 0)
        let afterEnable = c.revealApplications
        c.refresh(now: 1); c.refresh(now: 2); c.refresh(now: 9)
        #expect(c.revealApplications == afterEnable)            // still above windows
        c.refresh(now: 10.3); #expect(c.revealApplications == afterEnable + 1)   // behind windows at once
        c.refresh(now: 20); c.refresh(now: 30)
        #expect(c.revealApplications == afterEnable + 1)
        c.setEnabled(false, now: 31)
    }
    @Test func onlyTheMainScreenShowsTheScene() {
        var screens = [a, b]
        let c = OverlayController(screens: { screens }, launchSeed: 5)
        c.setEnabled(true, now: 0)
        #expect(c.characterDisplayID == 1)
        #expect((c.windows[1]?.contentView as? SnowView)?.showsCharacters == true && (c.windows[2]?.contentView as? SnowView)?.showsCharacters == false)
        screens = [b, a]; c.refresh(now: 1)
        #expect(c.characterDisplayID == 2 && (c.windows[2]?.contentView as? SnowView)?.showsCharacters == true)
        #expect((c.windows[1]?.contentView as? SnowView)?.showsCharacters == false)
        screens = []; c.refresh(now: 2); #expect(c.characterDisplayID == nil)
        c.setEnabled(false, now: 3)
    }
    @Test func theChosenScreenShowsTheSceneWhileItIsThere() {
        var screens = [a, b]
        let c = OverlayController(screens: { screens }, launchSeed: 5)
        c.setEnabled(true, now: 0)
        c.sceneScreenID = 2
        #expect(c.characterDisplayID == 2 && c.windows[2]?.snowView?.showsCharacters == true && c.windows[1]?.snowView?.showsCharacters == false)
        screens = [a]; c.refresh(now: 1)
        #expect(c.characterDisplayID == 1)                                   // unplugged: the main screen takes the scene
        screens = [a, b]; c.refresh(now: 2)
        #expect(c.characterDisplayID == 2)                                   // plugged back in: the chosen screen takes it back
        c.sceneScreenID = nil
        #expect(c.characterDisplayID == 1)
        c.setEnabled(false, now: 3)
    }
    @Test func everyScreenSharesOneSetOfPipelines() {
        let c = OverlayController(screens: { [a, b] }, launchSeed: 5)
        c.setEnabled(true, now: 0)
        let one = (c.windows[1]?.contentView as? SnowView)?.renderer, two = (c.windows[2]?.contentView as? SnowView)?.renderer
        #expect(one != nil && two != nil && one !== two && one?.pipelines === two?.pipelines)
        c.setEnabled(false, now: 1)
    }
    func halfPast() -> WallClock {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return WallClock(offset: f.date(from: "2026-12-03T10:30:00")!.timeIntervalSince(Date()))
    }
    @Test func eventsPlayOnTheMainScreenOnly() {
        let c = OverlayController(screens: { [a, b] }, launchSeed: 5, localTime: LocalTime(wallClock: halfPast()))
        c.setEnabled(true, now: 0)
        c.play(.sleigh)
        let main = c.windows[1]?.contentView as? SnowView, other = c.windows[2]?.contentView as? SnowView
        var mainFrame = main?.makeFrame(dt: 1.0 / 60), otherFrame = other?.makeFrame(dt: 1.0 / 60)
        (0..<60).forEach { _ in mainFrame = main?.makeFrame(dt: 1.0 / 60); otherFrame = other?.makeFrame(dt: 1.0 / 60) }
        #expect(mainFrame?.eventShapes.isEmpty == false && otherFrame?.eventShapes.isEmpty == true)
        c.setEnabled(false, now: 1)
    }
    @Test func aMenuShowLiftsTheOverlayAboveWindows() {
        let c = OverlayController(screens: { [a] }, launchSeed: 5, localTime: LocalTime(wallClock: halfPast()))
        c.setEnabled(true, now: 0)
        c.refresh(now: 20)                                                   // the switch-on reveal is long over
        #expect(c.windows[1]?.level == OverlayLayer.behindWindows.windowLevel)
        #expect(c.play(.sleigh, lift: true, now: 20))
        c.refresh(now: 21)
        #expect(c.windows[1]?.level == OverlayLayer.aboveWindows.windowLevel)
        c.refresh(now: 20 + Sleigh.duration + 0.1)
        #expect(c.windows[1]?.level == OverlayLayer.behindWindows.windowLevel && c.windows[1]?.alphaValue == 1)
        c.setEnabled(false, now: 40)
    }
    @Test func aMenuFireworksShowHoldsAboveWindowsUntilItsLastSparks() {
        let c = OverlayController(screens: { [a] }, launchSeed: 5, localTime: LocalTime(wallClock: halfPast()))
        c.setEnabled(true, now: 0)
        c.refresh(now: 20)
        let duration = SceneEvents.menuFireworks
        #expect(c.play(.fireworks(duration: duration), lift: true, now: 20))
        c.refresh(now: 20 + duration + 1.0)                                  // the last burst's sparks still fly
        #expect(c.windows[1]?.level == OverlayLayer.aboveWindows.windowLevel)
        c.refresh(now: 20 + duration + Fireworks.longestLife + 0.1)
        #expect(c.windows[1]?.level == OverlayLayer.behindWindows.windowLevel)
        c.setEnabled(false, now: 50)
    }
    @Test func aSecondLiftedShowKeepsTheLaterEnd() {
        let c = OverlayController(screens: { [a] }, launchSeed: 5, localTime: LocalTime(wallClock: halfPast()))
        c.setEnabled(true, now: 0)
        c.refresh(now: 20)
        let fireworks = SceneEvents.Show.fireworks(duration: SceneEvents.menuFireworks)
        #expect(c.play(fireworks, lift: true, now: 20) && c.play(.sleigh, lift: true, now: 21))
        c.refresh(now: 21 + Sleigh.duration + 0.1)                           // the sleigh's own reveal would be over
        #expect(c.windows[1]?.level == OverlayLayer.aboveWindows.windowLevel)
        c.refresh(now: 20 + fireworks.duration + 0.1)
        #expect(c.windows[1]?.level == OverlayLayer.behindWindows.windowLevel)
        c.setEnabled(false, now: 50)
    }
    @Test func aShowIsNotQueuedWhileSwitchedOff() {
        let c = OverlayController(screens: { [a] }, launchSeed: 5, localTime: LocalTime(wallClock: halfPast()))
        c.setEnabled(true, now: 0)
        c.refresh(now: 20)                                                   // the switch-on reveal is over
        c.setEnabled(false, now: 21)
        #expect(!c.play(.sleigh) && !c.play(.sleigh, lift: true, now: 22))
        #expect(!c.isRevealTicking && c.windows[1]?.level == OverlayLayer.behindWindows.windowLevel)   // nothing was lifted
        c.setEnabled(true, now: 23)
        let main = c.windows[1]?.contentView as? SnowView
        var frame = main?.makeFrame(dt: 1.0 / 60)
        (0..<60).forEach { _ in frame = main?.makeFrame(dt: 1.0 / 60) }
        #expect(frame?.eventShapes.isEmpty == true)
        c.setEnabled(false, now: 24)
    }
    func yielding() -> RepeatingTask { RepeatingTask(pause: { await Task.yield() }) }
    @Test func theRevealStopsTickingWhenItIsOver() async {
        var now: TimeInterval = 0
        let c = OverlayController(screens: { [a] }, clock: { now }, launchSeed: 5, revealTicker: yielding())
        c.setEnabled(true, now: 0)
        #expect(c.isRevealTicking)
        now = 5
        for _ in 0..<10 { await Task.yield() }
        #expect(c.isRevealTicking && c.windows[1]?.level == OverlayLayer.aboveWindows.windowLevel)
        now = 20
        var yields = 0
        while c.isRevealTicking, yields < 100 {
            await Task.yield()
            yields += 1
        }
        #expect(!c.isRevealTicking && c.windows[1]?.level == OverlayLayer.behindWindows.windowLevel)
        c.setEnabled(false, now: 21)
    }
    @Test func switchingOffStopsTheTicking() {
        let c = OverlayController(screens: { [a] }, launchSeed: 5)
        c.setEnabled(true, now: 0); #expect(c.isRevealTicking)
        c.setEnabled(false, now: 1); #expect(!c.isRevealTicking)
    }
    @Test func aMenuShowStartsTheTickingAgain() {
        let c = OverlayController(screens: { [a] }, launchSeed: 5, localTime: LocalTime(wallClock: halfPast()))
        c.setEnabled(true, now: 0)
        c.refresh(now: 20)                                                   // the switch-on reveal is over
        #expect(!c.isRevealTicking)
        c.play(.sleigh, lift: true, now: 20)
        #expect(c.isRevealTicking)
        c.setEnabled(false, now: 21)
    }
    @Test func aReleasedControllerStopsFollowing() async {
        var screenReads = 0
        var controller: OverlayController? = OverlayController(screens: {
            screenReads += 1
            return [a]
        }, launchSeed: 5, revealTicker: yielding())
        controller?.start()
        controller?.setEnabled(true, now: 0)
        controller?.setEnabled(false, now: 1)
        weak let watched = controller
        controller = nil
        for _ in 0..<10 { await Task.yield() }
        #expect(watched == nil)
        let reads = screenReads
        NotificationCenter.default.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
        for _ in 0..<10 { await Task.yield() }
        #expect(screenReads == reads)                                        // no controller is left to refresh
    }
    @Test func optionsReachEveryViewAlsoWhileOff() {
        var screens = [a]
        let c = OverlayController(screens: { screens }, launchSeed: 5)
        c.setEnabled(true, now: 0); c.setEnabled(false, now: 1)
        c.options = SceneOptions(showsGarland: false, holiday: .newYear)
        screens = [a, b]; c.refresh(now: 2)
        #expect(!c.windows.isEmpty && c.windows.values.allSatisfy { $0.snowView?.options == c.options } && c.options.holiday == .newYear)
    }
    @Test func theViewsGetTheLayersAndTheSystemsFlagsWhateverWasAssigned() {
        let c = OverlayController(screens: { [a] }, launchSeed: 5)
        c.setEnabled(true, now: 0)
        var assigned = SceneOptions()
        assigned.fadesUnderPointer = true; assigned.reducesMotion = true
        c.options = assigned
        let view = c.windows[1]?.snowView
        #expect(c.options == assigned)
        #expect(view?.options.fadesUnderPointer == false && view?.options.reducesMotion == false)
        c.chosenLayer = .aboveWindows; c.reducesMotion = true
        #expect(view?.options.fadesUnderPointer == true && view?.options.reducesMotion == true)
        c.setEnabled(false, now: 1)
    }
    @Test func aLayerChangeAppliesAtOnce() {
        var now: TimeInterval = 0
        let c = OverlayController(screens: { [a] }, clock: { now }, launchSeed: 5)
        c.setEnabled(true)
        now = 20; c.refresh()
        #expect(c.windows[1]?.level == OverlayLayer.behindWindows.windowLevel && c.windows[1]?.snowView?.options.fadesUnderPointer == false)
        c.chosenLayer = .aboveWindows
        #expect(c.windows[1]?.level == OverlayLayer.aboveWindows.windowLevel && c.windows[1]?.snowView?.options.fadesUnderPointer == true)
        c.options = SceneOptions(showsSign: false)
        #expect(c.windows[1]?.snowView?.options.fadesUnderPointer == true)  // the controller keeps its own field
        c.chosenLayer = .behindWindows
        #expect(c.windows[1]?.level == OverlayLayer.behindWindows.windowLevel)
        c.setEnabled(false)
    }
    @Test func reducedMotionCalmsEveryView() {
        let c = OverlayController(screens: { [a, b] }, launchSeed: 5)
        c.parameters = .blizzard; c.setEnabled(true)
        c.reducesMotion = true
        #expect(!c.windows.isEmpty && c.windows.values.allSatisfy { $0.snowView?.parameters == .calm && $0.snowView?.options.reducesMotion == true } && c.parameters == .blizzard)
        c.options = SceneOptions(showsSign: false)
        #expect(c.windows.values.allSatisfy { $0.snowView?.options.reducesMotion == true })
        c.reducesMotion = false
        #expect(c.windows.values.allSatisfy { $0.snowView?.parameters == .blizzard && $0.snowView?.options.reducesMotion == false })
        c.setEnabled(false)
    }
    @Test func theThemeReachesEveryView() {
        let c = OverlayController(screens: { [a, b] }, launchSeed: 5)
        c.setEnabled(true)
        c.options = SceneOptions(theme: .frost)
        #expect(!c.windows.isEmpty && c.windows.values.allSatisfy { $0.snowView?.options.theme == .frost })
        c.setEnabled(false)
    }
    @Test func reducedMotionLiftsNothingForAShowItRefuses() {
        let c = OverlayController(screens: { [a] }, launchSeed: 5, localTime: LocalTime(wallClock: halfPast()))
        c.setEnabled(true, now: 0)
        c.refresh(now: 20)                                                   // the switch-on reveal is over
        c.reducesMotion = true
        let fireworks = SceneEvents.Show.fireworks(duration: SceneEvents.menuFireworks)
        #expect(!c.play(.sleigh, lift: true, now: 20) && !c.play(fireworks, lift: true, now: 20) && !c.play(.starFlare, lift: true, now: 20))
        #expect(!c.isRevealTicking && c.windows[1]?.level == OverlayLayer.behindWindows.windowLevel)   // nothing was lifted
        #expect(c.play(.bubble, now: 20))
        c.setEnabled(false, now: 21)
    }
    @Test func reducedMotionEndsARunningShowAndItsLift() throws {
        var now: TimeInterval = 0
        let c = OverlayController(screens: { [a] }, clock: { now }, launchSeed: 5, localTime: LocalTime(wallClock: halfPast()), revealTicker: yielding())
        c.setEnabled(true)
        now = 20; c.refresh()                                                // the switch-on reveal is over
        let view = try #require(c.windows[1]?.snowView)
        func sign() -> [String]? { view.makeFrame(dt: 1.0 / 60).labels.first?.content.lines.map(\.text) }
        let countdown = sign()
        #expect(c.play(.fireworks(duration: SceneEvents.menuFireworks), lift: true))
        // The fireworks run, lifted; started from the menu, they leave the sign saying what the date says.
        #expect(countdown != nil && sign() == countdown && c.windows[1]?.level == OverlayLayer.aboveWindows.windowLevel)
        now = 21; c.reducesMotion = true
        #expect(c.windows[1]?.level == OverlayLayer.behindWindows.windowLevel && !c.isRevealTicking)
        c.setEnabled(false)
    }
}
