import AppKit
import Testing
@testable import XmasTime

@Test func revealHoldsAboveWindows() {
    #expect(RevealSchedule.layer(elapsed: 0, chosen: .behindWindows) == .aboveWindows)
    #expect(RevealSchedule.layer(elapsed: 9.99, chosen: .behindWindows) == .aboveWindows)
}
@Test func revealMovesBehindWindowsAtOnce() {
    #expect(RevealSchedule.layer(elapsed: 9.999, chosen: .behindWindows) == .aboveWindows)
    #expect(RevealSchedule.layer(elapsed: 10, chosen: .behindWindows) == .behindWindows)
    #expect(RevealSchedule.layer(elapsed: 10.3, chosen: .behindWindows) == .behindWindows)
    #expect(RevealSchedule.layer(elapsed: 5.999, chosen: .behindWindows, hold: 6) == .aboveWindows)
    #expect(RevealSchedule.layer(elapsed: 6, chosen: .behindWindows, hold: 6) == .behindWindows)
}
@Test func revealEndsBehindWindows() {
    #expect(RevealSchedule.layer(elapsed: 11.2, chosen: .behindWindows) == .behindWindows)
    #expect(RevealSchedule.layer(elapsed: 1_000_000, chosen: .behindWindows) == .behindWindows)
}
@Test func negativeElapsedCountsAsZero() {
    #expect(RevealSchedule.layer(elapsed: -5, chosen: .behindWindows) == .aboveWindows)
}
@Test func aboveWindowsStaysAbove() {
    [0.0, 10.3, 10.9, 50].forEach { e in
        #expect(RevealSchedule.layer(elapsed: e, chosen: .aboveWindows) == .aboveWindows)
    }
}
@Test func levelsAreOrdered() {
    #expect(OverlayLayer.behindWindows.windowLevel.rawValue < NSWindow.Level.normal.rawValue)
    #expect(OverlayLayer.aboveWindows.windowLevel.rawValue > NSWindow.Level.normal.rawValue)
    #expect(OverlayLayer.aboveWindows.windowLevel.rawValue < NSWindow.Level.mainMenu.rawValue)
}
