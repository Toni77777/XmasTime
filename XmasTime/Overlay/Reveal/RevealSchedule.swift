import Foundation

/// After switch-on, and while a show started from a menu plays, the overlay is held above all windows, then moves
/// behind them at once; it is never dimmed, so the scene does not blink on the way.
enum RevealSchedule {
    static let holdDuration: TimeInterval = 10

    /// The overlay's layer `elapsed` seconds after the reveal started, held above windows for `hold` seconds.
    /// Negative elapsed counts as zero.
    static func layer(elapsed: TimeInterval, chosen: OverlayLayer, hold: TimeInterval = holdDuration) -> OverlayLayer {
        chosen == .behindWindows && max(0, elapsed) >= hold ? .behindWindows : .aboveWindows
    }
}
