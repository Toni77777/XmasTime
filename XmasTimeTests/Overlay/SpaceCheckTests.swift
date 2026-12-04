import AppKit
import Testing
@testable import XmasTime

@Test func theCheckComesFromAHiddenSetting() {
    let t = TestDefaults(); defer { t.remove() }
    #expect(SpaceCheck(defaults: t.defaults) == .activeSpace)
    t.defaults.set("windowList", forKey: SpaceCheck.defaultsKey); #expect(SpaceCheck(defaults: t.defaults) == .windowList)
    t.defaults.set("everywhere", forKey: SpaceCheck.defaultsKey); #expect(SpaceCheck(defaults: t.defaults) == .everywhere)
    t.defaults.set("sideways", forKey: SpaceCheck.defaultsKey); #expect(SpaceCheck(defaults: t.defaults) == .activeSpace)
    #expect(SpaceCheck.standard == .everywhere)                          // the hosted test run
}
@Test func theWindowListFindsTheOwnWindowInTheSandbox() {
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 40, height: 40), styleMask: .borderless, backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    window.animationBehavior = .none                                     // ordered out at once, not after a fade
    window.orderFrontRegardless()
    CATransaction.flush()                                                // the window server learns of an order change at the flush
    // Found by its own number whichever Space is in front, a full-screen app's too; only its on-screen flag depends on that.
    #expect(SpaceCheck.windowInfo(window)?[kCGWindowNumber as String] as? Int == window.windowNumber)
    #expect(SpaceCheck.everywhere.showsOnCurrentSpace(window) && !SpaceCheck.simulatedFullScreen.showsOnCurrentSpace(window))
    window.orderOut(nil)
    CATransaction.flush()
    #expect(!SpaceCheck.windowList.showsOnCurrentSpace(window))
}
