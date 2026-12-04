import Foundation
import simd

/// The side of the screen the character group stands on.
nonisolated enum SceneCorner: String, CaseIterable {
    case right
    case left
}

/// Where the scene's figures stand, scaled from the overlay's size.
/// Coordinates are points with the origin at the top-left and y growing downward.
/// The figures are always placed for the right corner; for the left corner they are flipped about the middle of the
/// overlay after they are built, so whatever is read from the screen under them is read at the mirrored x.
nonisolated struct SceneLayout: Equatable {
    static let referenceHeight: Float = 690
    static let minimumWidthInUnits: Float = 480

    /// The overlay size in points; non-finite or negative sides count as 0.
    let size: SIMD2<Float>
    let corner: SceneCorner

    init(size: SIMD2<Float>, corner: SceneCorner = .right) {
        func usable(_ side: Float) -> Float { side.isFinite && side >= 0 ? side : 0 }
        self.size = SIMD2(usable(size.x), usable(size.y))
        self.corner = corner
    }

    var unit: Float { size.y / Self.referenceHeight }
    var fitsCharacters: Bool { unit > 0 && size.x >= Self.minimumWidthInUnits * unit }
    var treeX: Float { size.x - 215 * unit }
    var snowmanX: Float { size.x - 92 * unit }
    var signX: Float { size.x - 335 * unit }
    /// Where the figures' footprint starts: the sign's left edge.
    var figuresLeft: Float { signX - 75 * unit }
    /// Where the figures' footprint ends: the snowman's right edge.
    var figuresRight: Float { snowmanX + 48 * unit }

    /// Where `x` of the right-corner placement lands on the screen, and back: flipped for the left corner.
    func mirroredX(_ x: Float) -> Float {
        corner == .left ? size.x - x : x
    }

    /// `point` with its x mirrored like `mirroredX`; nil stays nil.
    func mirrored(_ point: SIMD2<Float>?) -> SIMD2<Float>? {
        guard corner == .left, let point else { return point }
        return SIMD2(size.x - point.x, point.y)
    }

    /// The top of the snow under `x` of the right-corner placement.
    func ground(at x: Float, drift: Drift) -> Float {
        size.y - drift.height(at: mirroredX(x))
    }
}
