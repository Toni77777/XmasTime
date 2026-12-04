import Testing
@testable import XmasTime

private let heldAbove = OverlayLayer.aboveWindows
private let behind = OverlayLayer.behindWindows

@Test func aFreshRevealHoldsForTheStandardTime() {
    var timeline = RevealTimeline()
    timeline.restart(at: 5)
    #expect(timeline.layer(at: 14.9, chosen: .behindWindows) == heldAbove)
    #expect(!timeline.isOver(at: 14.9))
    #expect(timeline.isOver(at: 15) && timeline.layer(at: 15, chosen: .behindWindows) == behind)
}

@Test func aShowHoldsForItsLength() {
    var timeline = RevealTimeline()
    timeline.restart(at: 0)
    timeline.hold(for: 6, from: 20)
    #expect(timeline.layer(at: 25.9, chosen: .behindWindows) == heldAbove)
    #expect(!timeline.isOver(at: 25.9))
    #expect(timeline.isOver(at: 26) && timeline.layer(at: 26, chosen: .behindWindows) == behind)
    #expect(timeline.layer(at: 100, chosen: .behindWindows) == behind)
}

@Test func aShorterShowKeepsTheLaterEnd() {
    var timeline = RevealTimeline()
    timeline.hold(for: 20, from: 20)
    timeline.hold(for: 6, from: 21)
    #expect(timeline.layer(at: 39.9, chosen: .behindWindows) == heldAbove)
    #expect(!timeline.isOver(at: 39.9))
    #expect(timeline.isOver(at: 40) && timeline.layer(at: 40, chosen: .behindWindows) == behind)
}

@Test func aLongerShowMovesTheEnd() {
    var timeline = RevealTimeline()
    timeline.hold(for: 6, from: 20)
    timeline.hold(for: 20, from: 21)
    #expect(!timeline.isOver(at: 30))
    #expect(!timeline.isOver(at: 40.9))
    #expect(timeline.isOver(at: 41))
}

@Test func endingGivesTheChosenLayerAtOnce() {
    var timeline = RevealTimeline(); timeline.restart(at: 0)
    timeline.end(at: 3)
    #expect(timeline.layer(at: 3, chosen: .behindWindows) == .behindWindows && timeline.isOver(at: 3))
}

@Test func chosenAboveWindowsStaysAbove() {
    var timeline = RevealTimeline()
    timeline.restart(at: 0)
    ([0, 9, 10.3, 11, 50] as [Double]).forEach { time in
        #expect(timeline.layer(at: time, chosen: .aboveWindows) == heldAbove)
    }
}
