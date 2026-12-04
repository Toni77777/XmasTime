import Foundation

/// When the current reveal started and how long it holds the overlay above windows.
struct RevealTimeline: Equatable {
    private(set) var start: TimeInterval = 0
    private(set) var hold: TimeInterval = RevealSchedule.holdDuration

    /// A fresh reveal with the standard hold, as after switch-on.
    mutating func restart(at now: TimeInterval) {
        start = now
        hold = RevealSchedule.holdDuration
    }

    /// Holds above windows from `now` for `duration`; a reveal still holding keeps its later end,
    /// so a short show does not cut a longer one short.
    mutating func hold(for duration: TimeInterval, from now: TimeInterval) {
        let heldUntil = max(start + hold, now + duration)
        start = now
        hold = heldUntil - now
    }

    /// Ends the reveal or the lift at `now`: the chosen layer from `now` on, and over from `now`.
    mutating func end(at now: TimeInterval) {
        start = now
        hold = 0
    }

    func layer(at now: TimeInterval, chosen: OverlayLayer) -> OverlayLayer {
        RevealSchedule.layer(elapsed: now - start, chosen: chosen, hold: hold)
    }

    /// True from the end of the hold.
    func isOver(at now: TimeInterval) -> Bool {
        now - start >= hold
    }
}
