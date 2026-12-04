import Foundation

/// Turns display timestamps into bounded simulation steps.
nonisolated struct FrameClock {
    static let maxStep: TimeInterval = 0.05

    private(set) var isPaused = false
    private var previous: TimeInterval?

    init() {}

    /// Seconds since the previous tick, in `0...maxStep`. Returns 0 for the first tick,
    /// for ticks while paused and for the first tick after `resume()`.
    mutating func tick(now: TimeInterval) -> Float {
        guard !isPaused else { return 0 }
        defer { previous = now }
        guard let previous else { return 0 }
        return Float(min(max(now - previous, 0), Self.maxStep))
    }

    mutating func pause() {
        isPaused = true
    }

    mutating func resume() {
        isPaused = false
        previous = nil
    }
}
