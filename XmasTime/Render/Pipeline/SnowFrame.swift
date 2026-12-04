/// The settled snow outline: one height per column, measured up from the ground line.
nonisolated struct DriftShape: Equatable {
    var heights: [Float]
    var columnWidth: Float
    var groundY: Float
}

/// Everything the renderer draws in one frame.
nonisolated struct SnowFrame {
    /// Shadow strength over dark backgrounds, where white snow is already visible.
    static let shadowStrengthDark: Float = 0.25
    /// Shadow strength over light backgrounds, where the shadow is what makes snow visible.
    static let shadowStrengthLight: Float = 0.55

    var viewportPoints: SIMD2<Float>
    var shadowStrength: Float
    var flakes: [FlakeInstance]
    var drift: DriftShape?
    /// `flakes[..<nearFlakeStart]` are far and drawn behind every shape, the rest near and drawn in front
    /// of the scene. Clamped to `0...flakes.count`.
    var nearFlakeStart: Int
    /// Drawn behind the drift.
    var backShapes: [ShapeVertex]
    /// Drawn in front of the drift.
    var sceneShapes: [ShapeVertex]
    /// Drawn last, over the near flakes and the event shapes.
    var glowShapes: [ShapeVertex]
    /// Adds the glow to what is below it; otherwise it is blended like the other shapes.
    var glowIsAdditive: Bool
    /// Drawn over the near flakes and under the glow, blended like the scene shapes.
    var eventShapes: [ShapeVertex]
    /// Drawn over the scene shapes and under the near flakes.
    var labels: [TextLabel]
    /// Pixels per point at which the labels are rasterised.
    var textScale: Float
    /// The opacity of the scene shapes; the other shapes, the drift and the flakes are drawn at full opacity, and the
    /// labels carry their own.
    var sceneOpacity: Float
    /// The shape and colour of the crystal flakes; dots take only the colour.
    var flakeLook: FlakeLook

    init(viewportPoints: SIMD2<Float>, shadowStrength: Float, flakes: [FlakeInstance], drift: DriftShape?,
         nearFlakeStart: Int = 0, backShapes: [ShapeVertex] = [], sceneShapes: [ShapeVertex] = [],
         glowShapes: [ShapeVertex] = [], glowIsAdditive: Bool = true,
         eventShapes: [ShapeVertex] = [], labels: [TextLabel] = [], textScale: Float = 2, sceneOpacity: Float = 1,
         flakeLook: FlakeLook = FlakeLook()) {
        self.viewportPoints = viewportPoints
        self.shadowStrength = shadowStrength
        self.flakes = flakes
        self.drift = drift
        self.nearFlakeStart = min(max(nearFlakeStart, 0), flakes.count)
        self.backShapes = backShapes
        self.sceneShapes = sceneShapes
        self.glowShapes = glowShapes
        self.glowIsAdditive = glowIsAdditive
        self.eventShapes = eventShapes
        self.labels = labels
        self.textScale = textScale
        self.sceneOpacity = sceneOpacity
        self.flakeLook = flakeLook
    }
}

nonisolated extension SnowFrame {
    static func shadowStrength(isDark: Bool) -> Float {
        isDark ? shadowStrengthDark : shadowStrengthLight
    }
}
