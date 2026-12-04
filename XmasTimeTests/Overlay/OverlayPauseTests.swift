import AppKit
import MetalKit
import Testing
@testable import XmasTime

private let a = ScreenGeometry(displayID: 1, frame: CGRect(x: 0, y: 0, width: 1512, height: 982), visibleFrame: CGRect(x: 0, y: 70, width: 1512, height: 875), scale: 2)
private let b = ScreenGeometry(displayID: 2, frame: CGRect(x: 1512, y: 0, width: 1920, height: 1080), visibleFrame: CGRect(x: 1512, y: 0, width: 1920, height: 1055), scale: 1)

@Test func aControllerWithoutWindowsReportsItsPauses() {
    let c = OverlayController(device: nil, screens: { [a] }); var reports: [AutopauseReason?] = []
    c.onPauseChange = { [weak c] in reports.append(c?.pauseReason) }
    c.autopause = .battery                                                   // off: no pause to report
    c.setEnabled(true); c.autopause = .heat; c.setEnabled(false)
    #expect(c.windows.isEmpty && reports == [.battery, .heat, nil])
}

private let drawableReason: Comment = "counts frames presented to a window's drawable, which a virtual Mac's display may not hand out"

/// The autopause and the screens that rest.
extension OverlayControllerWithDevice {
    @Test(.notOnCI(drawableReason)) func aPauseHidesAndFreezesTheSnowAndItsEndShowsAFreshFrameFirst() async throws {
        let c = OverlayController(screens: { [a] }, launchSeed: 5)
        c.setEnabled(true)
        let window = try #require(c.windows[1]), view = try #require(window.snowView)
        #expect(view.immediateFrames == 1 && view.immediateFrameAlpha == 0 && window.alphaValue == 1)   // switch-on takes the same path
        c.autopause = .lowPowerMode
        #expect(!window.isVisible && !view.isRunning && c.pauseReason == .lowPowerMode)
        let frozen = view.simulationTime
        try await Task.sleep(for: .milliseconds(200))
        #expect(view.simulationTime == frozen)
        c.autopause = nil
        #expect(window.isVisible && window.alphaValue == 1 && view.isRunning && c.pauseReason == nil)
        #expect(view.immediateFrames == 2 && view.immediateFrameAlpha == 0 && view.simulationTime == frozen)
        c.setEnabled(false)
    }
    @Test func leavingAPauseBringsNoReveal() {
        var now: TimeInterval = 0
        let c = OverlayController(screens: { [a] }, clock: { now }, launchSeed: 5, revealTicker: yielding())
        c.setEnabled(true)
        now = 20; c.refresh()
        let applications = c.revealApplications
        c.autopause = .screenLocked
        now = 30; c.autopause = nil
        #expect(c.windows[1]?.level == OverlayLayer.behindWindows.windowLevel && !c.isRevealTicking && c.revealApplications == applications)
        c.setEnabled(false)
    }
    @Test func aPauseEndsARunningReveal() {
        var now: TimeInterval = 0
        let c = OverlayController(screens: { [a] }, clock: { now }, launchSeed: 5, revealTicker: yielding())
        c.setEnabled(true)
        #expect(c.windows[1]?.level == OverlayLayer.aboveWindows.windowLevel)
        now = 3; c.autopause = .screensAsleep
        #expect(!c.isRevealTicking)
        now = 5; c.autopause = nil
        #expect(c.windows[1]?.level == OverlayLayer.behindWindows.windowLevel && !c.isRevealTicking)
        c.setEnabled(false)
    }
    @Test func aPauseEndsALiftedShow() {
        var now: TimeInterval = 0
        let c = OverlayController(screens: { [a] }, clock: { now }, launchSeed: 5, localTime: LocalTime(wallClock: halfPast()), revealTicker: yielding())
        c.setEnabled(true)
        now = 20; c.refresh()                                                // the switch-on reveal is long over
        #expect(c.play(.sleigh, lift: true))
        #expect(c.windows[1]?.level == OverlayLayer.aboveWindows.windowLevel && c.isRevealTicking)
        now = 21; c.autopause = .screenLocked
        #expect(!c.isRevealTicking && c.windows[1]?.isVisible == false)
        now = 22; c.autopause = nil                                          // long before the sleigh's lift would end
        #expect(c.windows[1]?.level == OverlayLayer.behindWindows.windowLevel && !c.isRevealTicking && c.windows[1]?.isVisible == true)
        c.setEnabled(false)
    }
    @Test(.notOnCI(drawableReason)) func switchingOnDuringAPauseShowsNothingUntilItEnds() throws {
        var now: TimeInterval = 0
        let c = OverlayController(screens: { [a] }, clock: { now }, launchSeed: 5, revealTicker: yielding())
        c.autopause = .lowPowerMode
        #expect(c.pauseReason == nil)                                           // off: no pause to report
        c.setEnabled(true)
        let window = try #require(c.windows[1])
        #expect(!window.isVisible && c.pauseReason == .lowPowerMode && !c.isRevealTicking && !c.play(.sleigh))
        now = 4; c.autopause = nil
        #expect(window.isVisible && window.level == OverlayLayer.behindWindows.windowLevel && window.snowView?.immediateFrames == 1)
        c.setEnabled(false)
    }
    @Test(.notOnCI(drawableReason)) func aScreenAddedDuringAPauseWaitsForTheEnd() {
        var screens = [a]
        let c = OverlayController(screens: { screens }, launchSeed: 5)
        c.setEnabled(true); c.autopause = .battery
        screens = [a, b]; c.refresh()
        #expect(c.windows[2]?.isVisible == false && c.windows[2]?.snowView?.isRunning == false)
        c.autopause = nil
        #expect(c.windows.values.allSatisfy { $0.isVisible && $0.alphaValue == 1 } && c.windows[2]?.snowView?.immediateFrames == 1)
        c.setEnabled(false)
    }
    @Test(.notOnCI(drawableReason)) func switchingOffDuringAPauseKeepsTheSnowHidden() {
        let c = OverlayController(screens: { [a] }, launchSeed: 5)
        c.setEnabled(true)
        c.autopause = .lowPowerMode; c.autopause = nil; c.autopause = .heat
        c.setEnabled(false); c.autopause = nil
        #expect(c.windows[1]?.isVisible == false && c.pauseReason == nil && c.windows[1]?.snowView?.immediateFrames == 2)
        c.setEnabled(true)
        #expect(c.windows[1]?.isVisible == true && c.windows[1]?.snowView?.immediateFrames == 3)
        c.setEnabled(false)
    }
    @Test(.notOnCI(drawableReason)) func aScreenOnAFullScreenSpaceRestsAndComesBackWithoutAShow() async throws {
        var onActive: Set<UInt32> = [1, 2]
        let workspace = NotificationCenter()
        let c = OverlayController(screens: { [a, b] }, launchSeed: 5, baseFrameRate: 60, workspaceCenter: workspace,
                                  isOnActiveSpace: { id, _ in onActive.contains(id) })
        c.start(); c.setEnabled(true)
        let one = try #require(c.windows[1]?.snowView), two = try #require(c.windows[2]?.snowView)
        #expect(c.restingDisplayIDs.isEmpty && one.preferredFramesPerSecond == 60)
        onActive = [2]; workspace.post(name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        await eventually { c.restingDisplayIDs == [1] }
        #expect(one.preferredFramesPerSecond == FrameRate.resting && one.isRunning && c.windows[1]?.isVisible == true)
        #expect(two.preferredFramesPerSecond == 60 && c.pauseReason == nil)
        onActive = []; workspace.post(name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        await eventually { c.restingDisplayIDs.count == 2 }
        #expect(c.pauseReason == .fullScreen && !c.play(.sleigh))
        onActive = [1, 2]; workspace.post(name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        await eventually { c.restingDisplayIDs.isEmpty }
        #expect(one.preferredFramesPerSecond == 60 && c.pauseReason == nil && one.immediateFrames == 1)   // never hidden, so no second show
        c.setEnabled(false)
    }
    @Test func aHiddenWindowNeverRests() {
        weak var watched: OverlayController?
        var seen: [AutopauseReason?] = []                                    // the pause in place each time the check is asked
        // As `-spaceCheck windowList` reads it, a hidden window is off the current Space.
        let c = OverlayController(screens: { [a, b] }, launchSeed: 5, isOnActiveSpace: { _, window in seen.append(watched?.pauseReason); return window.isVisible })
        watched = c
        var reports = 0
        c.onPauseChange = { reports += 1 }
        c.setEnabled(true); c.setEnabled(false); c.setEnabled(true)         // the second time the windows wait hidden while refresh reads the Spaces
        #expect(!seen.isEmpty && seen.allSatisfy { $0 == nil } && c.restingDisplayIDs.isEmpty && c.pauseReason == nil && reports == 0)   // no full-screen pause on the way
        c.setEnabled(false)
    }
    @Test func noScreenRestsWhileTheSnowIsHidden() {
        let c = OverlayController(screens: { [a] }, launchSeed: 5, baseFrameRate: 60, isOnActiveSpace: { _, _ in false })
        c.setEnabled(true); #expect(c.restingDisplayIDs == [1] && c.pauseReason == .fullScreen)
        c.autopause = .heat; #expect(c.restingDisplayIDs.isEmpty && c.pauseReason == .heat)
        c.autopause = nil
        #expect(c.restingDisplayIDs == [1] && c.pauseReason == .fullScreen && c.windows[1]?.snowView?.preferredFramesPerSecond == FrameRate.resting)
        c.setEnabled(false); #expect(c.restingDisplayIDs.isEmpty && c.pauseReason == nil)
    }
    @Test func heatHalvesTheFrameRate() {
        let c = OverlayController(screens: { [a] }, launchSeed: 5, baseFrameRate: 60)
        c.setEnabled(true)
        c.thermal = .serious
        #expect(c.windows[1]?.snowView?.preferredFramesPerSecond == 30)
        c.thermal = .nominal
        #expect(c.windows[1]?.snowView?.preferredFramesPerSecond == 60)
        c.setEnabled(false)
    }
    @Test func everyPauseChangeIsReported() {
        let c = OverlayController(screens: { [a] }, launchSeed: 5); var reports = 0
        c.onPauseChange = { reports += 1 }
        c.setEnabled(true)
        c.autopause = .battery; c.autopause = .battery
        #expect(reports == 1)
        c.autopause = .lowPowerMode; c.autopause = nil
        #expect(reports == 3)
        c.autopause = .heat; c.setEnabled(false)
        #expect(reports == 5 && c.pauseReason == nil)                         // switching off ends the reported pause
    }
    @Test func aFullScreenPauseIsReported() {
        var onActive = true, reports: [AutopauseReason?] = []
        let c = OverlayController(screens: { [a] }, launchSeed: 5, isOnActiveSpace: { _, _ in onActive })
        c.onPauseChange = { [weak c] in reports.append(c?.pauseReason) }
        c.setEnabled(true)
        onActive = false; c.refresh()
        onActive = true; c.refresh()
        #expect(reports == [.fullScreen, nil])
        c.setEnabled(false)
    }
}
