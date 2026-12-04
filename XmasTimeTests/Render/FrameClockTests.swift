import Foundation
import Testing
@testable import XmasTime

@Test func firstTickIsZero() { var c = FrameClock(); #expect(c.tick(now: 100) == 0) }
@Test func tickReturnsElapsed() {
    var c = FrameClock(); _ = c.tick(now: 100)
    #expect(abs(c.tick(now: 100.016) - 0.016) < 0.0001)
}
@Test func tickClampsLongGap() {          // the Mac slept for an hour
    var c = FrameClock(); _ = c.tick(now: 100)
    #expect(c.tick(now: 3700) == 0.05)
}
@Test func timeGoingBackwardsGivesZero() {
    var c = FrameClock(); _ = c.tick(now: 100)
    #expect(c.tick(now: 99) == 0)
}
@Test func pausedClockDoesNotAdvance() {
    var c = FrameClock(); _ = c.tick(now: 100); c.pause()
    #expect(c.tick(now: 101) == 0)
    c.resume()
    #expect(c.tick(now: 200) == 0)        // the paused gap is not replayed
    #expect(abs(c.tick(now: 200.02) - 0.02) < 0.0001)
}
