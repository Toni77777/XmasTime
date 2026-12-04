import Foundation
import Testing
@testable import XmasTime

@Test func startsEnabled() { #expect(AppState().isEnabled) }

@Test func toggleTwiceRestoresState() {
    let state = AppState(); var calls: [Bool] = []
    state.onEnabledChange = { calls.append($0) }
    state.toggle(); state.toggle()
    #expect(state.isEnabled)
    #expect(calls == [false, true])
}

@Test func settingSameValueDoesNotNotify() {
    let state = AppState(); var calls = 0
    state.onEnabledChange = { _ in calls += 1 }
    state.setEnabled(true)
    #expect(calls == 0)
}

@Test func testRunIsDetected() { #expect(AppEnvironment.isRunningTests) }

@Test func showsNeedTheSnowAndMetal() {
    let s = AppState(); #expect(s.canPlayShows)
    s.isRenderingAvailable = false; #expect(!s.canPlayShows)
    s.isRenderingAvailable = true; s.toggle(); #expect(!s.canPlayShows)
}
@Test func showsWaitForTheEndOfAPause() {
    let s = AppState(); s.pauseReason = .battery
    #expect(!s.canPlayShows)
}
@Test func showsWaitWhileMotionIsReduced() {
    let s = AppState(); s.reducesMotion = true
    #expect(!s.canPlayShows)
}
