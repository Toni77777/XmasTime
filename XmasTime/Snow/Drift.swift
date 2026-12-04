import Foundation

/// The height map of snow that has settled along the bottom of a screen, on top of the ground under it.
/// Column `i` sits at `x = i * columnWidth`; heights are in points.
nonisolated struct Drift: Equatable {
    static let columnWidth: Float = 8
    static let maxHeight: Float = 60
    /// A column's own cap is never below this share of `maxHeight`.
    static let minCapFraction: Float = 0.65
    /// The largest height difference between neighbours that stays put, in points.
    static let reposeStep: Float = 3
    static let depositPerLanding: Float = 0.26
    /// Points per second while the snow is off.
    static let settleRate: Float = 0.05

    /// The snow, one value per column.
    private(set) var heights: [Float]
    /// The ground under the snow, one value per column, in points; all zero unless a hill has been set.
    private(set) var base: [Float]
    /// The highest each column can grow, one per column; varies slowly along the screen.
    private(set) var caps: [Float]
    private var width: Float
    /// Phases of the waves that shape `caps`, drawn from the seed.
    private let phases: [Float]

    init(width: Float, seed: UInt64 = 0) {
        let usable = Self.sanitized(width)
        self.width = usable
        let count = Self.columnCount(for: usable)
        heights = Array(repeating: 0, count: count)
        base = Array(repeating: 0, count: count)
        var random = SeededRandom(seed: seed)
        phases = (0..<3).map { _ in Float.random(in: 0...(2 * .pi), using: &random) }
        caps = Self.caps(count: count, phases: phases)
    }

    /// The top of the snow, one value per column: `base` plus `heights`.
    var surface: [Float] {
        zip(base, heights).map { $0 + $1 }
    }

    /// Sets the ground under the snow from its height at each column's x. Negative and non-finite values count as 0.
    mutating func setBase(_ height: (Float) -> Float) {
        base = base.indices.map { i in
            let value = height(Float(i) * Drift.columnWidth)
            return value.isFinite && value > 0 ? value : 0
        }
    }

    /// Keeps the heights of the columns that still exist, starts new columns at 0 and gives every
    /// column the cap it would have had from the start; the ground becomes flat again, for whoever owns
    /// the drift to set. An unchanged width changes nothing.
    mutating func setWidth(_ newWidth: Float) {
        let usable = Self.sanitized(newWidth)
        guard usable != width else { return }
        let count = Self.columnCount(for: usable)
        caps = Self.caps(count: count, phases: phases)
        heights = (0..<count).map { i in i < heights.count ? min(caps[i], heights[i]) : 0 }
        base = Array(repeating: 0, count: count)
        width = usable
    }

    /// The surface, the ground plus the snow: linear between columns; 0 outside `0...width` and for NaN.
    func height(at x: Float) -> Float {
        guard x.isFinite, x >= 0, x <= width else { return 0 }
        let position = x / Drift.columnWidth
        let index = min(Int(position.rounded(.down)), heights.count - 2)
        let fraction = position - Float(index)
        let low = base[index] + heights[index], high = base[index + 1] + heights[index + 1]
        return low + (high - low) * fraction
    }

    /// Adds to the nearest column and half as much to each neighbour that exists.
    /// An edge column has half the catchment and one neighbour, so what it receives
    /// and what it gives to its neighbour are doubled.
    mutating func deposit(at x: Float) {
        guard x.isFinite, x >= 0, x <= width else { return }
        let nearest = min(Int((x / Drift.columnWidth).rounded()), heights.count - 1)
        let share: Float = isEdge(nearest) ? 2 : 1
        raise(nearest, by: Drift.depositPerLanding)
        raise(nearest - 1, by: Drift.depositPerLanding / 2 * share)
        raise(nearest + 1, by: Drift.depositPerLanding / 2 * share)
    }

    /// One angle-of-repose step: wherever neighbours differ by more than `reposeStep`,
    /// part of the excess slides from the higher column to the lower one.
    /// Transfers are computed from the heights before the step and applied together.
    mutating func relax(dt: Float) {
        guard dt > 0 else { return }
        let factor = min(1, 4 * dt)
        var change = Array(repeating: Float(0), count: heights.count)
        for i in 0..<(heights.count - 1) {
            let difference = heights[i] - heights[i + 1]
            guard abs(difference) > Drift.reposeStep else { continue }
            let amount = (abs(difference) - Drift.reposeStep) / 2 * factor
            let (high, low) = difference > 0 ? (i, i + 1) : (i + 1, i)
            change[high] -= amount
            change[low] += amount
        }
        for i in heights.indices {
            heights[i] = min(caps[i], heights[i] + change[i])
        }
    }

    /// Takes every bit of snow away; the ground under it stays.
    mutating func clearSnow() {
        heights = Array(repeating: 0, count: heights.count)
    }

    /// Lowers every column by `settleRate * seconds`, never below 0.
    mutating func settle(seconds: Float) {
        guard seconds > 0 else { return }
        let drop = Drift.settleRate * seconds
        for i in heights.indices {
            heights[i] = max(0, heights[i] - drop)
        }
    }

    /// Negative, NaN and infinite widths become 0.
    private static func sanitized(_ width: Float) -> Float {
        width.isFinite && width >= 0 ? width : 0
    }

    private static func columnCount(for width: Float) -> Int {
        max(2, Int((width / Drift.columnWidth).rounded(.up)) + 1)
    }

    /// Varies slowly along the screen; column `i` gets the same cap for any width.
    private static func caps(count: Int, phases: [Float]) -> [Float] {
        (0..<count).map { i in
            let x = Float(i) * Drift.columnWidth
            let waves = sin(2 * .pi * x / 260 + phases[0]) + sin(2 * .pi * x / 430 + phases[1])
                + sin(2 * .pi * x / 710 + phases[2])
            let n = waves / 3
            return Drift.maxHeight * (Drift.minCapFraction + (1 - Drift.minCapFraction) * (0.5 + 0.5 * n))
        }
    }

    private func isEdge(_ index: Int) -> Bool {
        index == 0 || index == heights.count - 1
    }

    /// Doubled for an edge column; never above the column's cap.
    private mutating func raise(_ index: Int, by amount: Float) {
        guard heights.indices.contains(index) else { return }
        let received = isEdge(index) ? amount * 2 : amount
        heights[index] = min(caps[index], heights[index] + received)
    }
}
