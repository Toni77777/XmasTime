import Foundation
import simd

/// The hill the characters stand on: flat under them, sloping away to both sides.
nonisolated enum Hill {
    /// Units between the top of the Dock and the top of the hill: the characters stand well clear of the Dock.
    static let clearance: Float = 87
    /// Units over which the hill falls to nothing on the left.
    static let leftSlope: Float = 330
    /// Units over which it falls on the right.
    static let rightSlope: Float = 60
    /// Of its height, where the right slope ends.
    static let rightShare: Float = 0.8

    /// The hill's height above the bottom of the overlay: the Dock's height (never below 0) plus `clearance` units;
    /// 0 when the unit is 0.
    static func top(layout: SceneLayout, dockHeight: Float) -> Float {
        let u = layout.unit
        guard u > 0 else { return 0 }
        let dock = dockHeight.isFinite ? max(0, dockHeight) : 0
        return dock + clearance * u
    }

    /// `top` from the sign's left edge to the snowman's right edge; smoothly down to 0 over `leftSlope` units on
    /// the left and down to `rightShare` of `top` over `rightSlope` units on the right.
    static func height(at x: Float, layout: SceneLayout, top: Float) -> Float {
        let u = layout.unit
        guard u > 0, top > 0, x.isFinite else { return 0 }
        let left = layout.figuresLeft
        let right = layout.figuresRight
        if x < left {
            return top * smoothstep(1 - (left - x) / (leftSlope * u))
        }
        if x > right {
            return top * (rightShare + (1 - rightShare) * smoothstep(1 - (x - right) / (rightSlope * u)))
        }
        return top
    }

    private static func smoothstep(_ t: Float) -> Float {
        let c = min(max(t, 0), 1)
        return c * c * (3 - 2 * c)
    }
}
