import CoreGraphics
import Testing
@testable import XmasTime

private let a = ScreenGeometry(displayID: 1, frame: CGRect(x: 0, y: 0, width: 1512, height: 982), visibleFrame: CGRect(x: 0, y: 70, width: 1512, height: 875), scale: 2)
private let b = ScreenGeometry(displayID: 2, frame: CGRect(x: 1512, y: 0, width: 1920, height: 1080), visibleFrame: CGRect(x: 1512, y: 0, width: 1920, height: 1055), scale: 1)

@Test func changesAddRemoveUpdate() {
    var aResized = a; aResized.frame.size = CGSize(width: 1800, height: 1169)
    let changes = OverlayPlan.changes(existing: [1: a, 2: b], current: [aResized])
    #expect(changes == OverlayPlan.Changes(add: [], remove: [2], update: [aResized]))
    #expect(OverlayPlan.changes(existing: [:], current: [a, b]).add == [a, b])
    #expect(OverlayPlan.changes(existing: [1: a], current: [a]) == OverlayPlan.Changes(add: [], remove: [], update: []))
}
@Test func overlayReachesTheBottomOfTheScreen() {
    #expect(a.overlayFrame == CGRect(x: 0, y: 0, width: 1512, height: 945) && a.overlaySize == SIMD2<Float>(1512, 945))
    var bare = a; bare.visibleFrame = a.frame
    #expect(bare.overlayFrame == a.frame)
    var sideDock = a; sideDock.visibleFrame = CGRect(x: 80, y: 0, width: 1432, height: 945)
    #expect(sideDock.overlayFrame == CGRect(x: 80, y: 0, width: 1432, height: 945))
    var tallerDock = a; tallerDock.visibleFrame = CGRect(x: 0, y: 90, width: 1512, height: 855)
    #expect(tallerDock.overlayFrame == a.overlayFrame)                     // the Dock's height no longer matters
    var odd = a; odd.visibleFrame = CGRect(x: 0, y: -50, width: 1512, height: 20)
    #expect(odd.overlayFrame.height == 0)
}
@Test func overlayPointIsMeasuredFromTheTopOfTheOverlay() {
    #expect(a.overlayPoint(fromGlobal: CGPoint(x: 100, y: 900)) == SIMD2<Float>(100, 45))   // the overlay tops out at y = 945
    #expect(a.overlayPoint(fromGlobal: CGPoint(x: 100, y: 70)) == SIMD2<Float>(100, 875))
}
@Test func overlayPointCoversTheDockStripButNotTheMenuBar() {
    #expect(a.overlayPoint(fromGlobal: CGPoint(x: 100, y: 30)) == SIMD2<Float>(100, 915))     // behind the Dock: inside
    #expect(a.overlayPoint(fromGlobal: CGPoint(x: 100, y: 960)) == nil)                         // menu bar strip
    #expect(a.overlayPoint(fromGlobal: CGPoint(x: 2000, y: 500)) == nil)
}
@Test func overlayPointUsesTheScreenOrigin() {
    #expect(b.overlayPoint(fromGlobal: CGPoint(x: 1612, y: 1000)) == SIMD2<Float>(100, 55))
}
@Test func visibleFrameChangeAloneIsAnUpdate() {
    var smaller = a; smaller.visibleFrame = CGRect(x: 0, y: 90, width: 1512, height: 855)
    #expect(OverlayPlan.changes(existing: [1: a], current: [smaller]) == OverlayPlan.Changes(add: [], remove: [], update: [smaller]))
}
@Test func scenePointFollowsThePointerIntoTheMenuBar() {
    #expect(a.scenePoint(fromGlobal: CGPoint(x: 100, y: 30)) == SIMD2<Float>(100, 915))      // inside the overlay: the same as overlayPoint
    #expect(a.scenePoint(fromGlobal: CGPoint(x: 100, y: 960)) == SIMD2<Float>(100, -15))     // in the menu bar: above the overlay
    #expect(a.scenePoint(fromGlobal: CGPoint(x: 100, y: 990)) == nil)                         // above the screen
    #expect(a.scenePoint(fromGlobal: CGPoint(x: 100, y: -5)) == nil)                          // below the screen
    #expect(a.scenePoint(fromGlobal: CGPoint(x: 2000, y: 500)) == nil)
}
@Test func overlayStaysBelowTheNotchWhenTheMenuBarHides() {
    var hidden = a; hidden.visibleFrame = CGRect(x: 0, y: 70, width: 1512, height: 912); hidden.safeAreaTop = 32
    #expect(hidden.overlayFrame == CGRect(x: 0, y: 0, width: 1512, height: 950))
    var noNotch = hidden; noNotch.safeAreaTop = 0
    #expect(noNotch.overlayFrame == CGRect(x: 0, y: 0, width: 1512, height: 982))
    var shown = a; shown.safeAreaTop = 32
    #expect(shown.overlayFrame == a.overlayFrame)                 // a menu bar lower than the notch decides
    var odd = a; odd.safeAreaTop = 5000
    #expect(odd.overlayFrame.height == 0)
}
@Test func bottomInsetIsTheDockHeight() {
    #expect(a.bottomInset == 70)
    var side = a; side.visibleFrame = CGRect(x: 80, y: 0, width: 1432, height: 945)
    #expect(side.bottomInset == 0)
    var odd = a; odd.visibleFrame = CGRect(x: 0, y: -20, width: 1512, height: 900)
    #expect(odd.bottomInset == 0)
}
