/// The outline the shader draws for a crystal flake. Dots stay round whatever the shape.
nonisolated enum FlakeShape: Equatable {
    /// Six rays with side branches.
    case branched
    /// A hexagon with six tapering arms.
    case plate
}

/// How the crystal flakes look in a frame.
nonisolated struct FlakeLook: Equatable {
    var shape: FlakeShape = .branched
    /// Straight RGB of the flake's body; the shadow keeps its own colour.
    var color = SIMD3<Float>(1, 1, 1)
}
