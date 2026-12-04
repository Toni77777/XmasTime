import CoreGraphics
import simd

/// A line drawn round each ring of a filled shape: its width in units and its straight RGBA colour.
nonisolated struct ThemeOutline: Equatable {
    var width: Float
    var color: SIMD4<Float>
}

/// One shape of a figure, with its paint in units about the anchor.
nonisolated enum ThemeShape {
    /// Filled; every subpath is a closed ring. With an outline, each ring is filled and then stroked closed.
    case fill(CGPath, paint: Paint, outline: ThemeOutline? = nil)
    /// A polyline `width` units wide, closed back to its first point when `closed`.
    case stroke([SIMD2<Float>], width: Float, paint: Paint, closed: Bool = false)
}

/// Where white snow settles on a figure; it grows with the scene's snow cap.
nonisolated enum SnowPlace: Equatable {
    /// SnowCap.lump at full height `height`, scaled by the cap. Outlined: flattened at 0.2 and outlined 1 unit in the
    /// theme's snow outline; otherwise flattened at 0.05 with no outline and skipped while the cap is at most 0.02.
    case lump(x: Float, y: Float, width: Float, height: Float, outlined: Bool)
    /// A band along the quadratic from `from` to `to`, out to the curve parameter `reach`, thickest
    /// (`thickness` at full cap) at its middle and growing toward `inward`, a unit vector. Skipped while the cap is at most 0.02.
    case ridge(from: SIMD2<Float>, control: SIMD2<Float>, to: SIMD2<Float>, reach: Float, thickness: Float, inward: SIMD2<Float>)
}

/// Shapes drawn in order, then their snow; all turned by `angle` (radians) about the anchor.
nonisolated struct FigureLayer {
    var angle: Float = 0
    var shapes: [ThemeShape]
    var snow: [SnowPlace] = []
}

/// A figure drawn layer by layer about its anchor. Positions and lengths are in units (1/690 of the overlay's height),
/// with the origin at the anchor and y growing downward.
nonisolated struct ThemeFigure {
    var layers: [FigureLayer]
}
