/// Per-flake data for the GPU. 24 bytes, same layout as `FlakeInstance` in Shaders.metal.
nonisolated struct FlakeInstance: Equatable {
    var center: SIMD2<Float>   // points, origin top-left
    var radius: Float          // points
    var alpha: Float           // 0...1
    var rotation: Float        // radians
    var crystal: Float         // 1 draws a six-ray crystal, 0 a dot

    init(center: SIMD2<Float>, radius: Float, alpha: Float, rotation: Float = 0, crystal: Float = 0) {
        self.center = center
        self.radius = radius
        self.alpha = alpha
        self.rotation = rotation
        self.crystal = crystal
    }

    /// Near flakes are more opaque than far ones, and the near ones are crystals.
    init(_ flake: Snowflake) {
        self.init(center: flake.position, radius: flake.radius, alpha: 0.45 + 0.55 * flake.depth,
                  rotation: flake.rotation, crystal: flake.isCrystal ? 1 : 0)
    }
}

nonisolated extension FlakeInstance {
    /// Flakes with a depth of at least `nearDepth` are drawn in front of the scene; the others behind it.
    static let nearDepth: Float = 0.45

    /// Replaces `instances` with far flakes first, then near ones, each group in its original order; returns where the
    /// near ones start. The array keeps its capacity, so refilling it allocates nothing once the caller has released the previous frame's
    /// array, as `SnowView.draw(in:)` does.
    static func split(_ flakes: [Snowflake], into instances: inout [FlakeInstance]) -> Int {
        instances.removeAll(keepingCapacity: true)
        instances.reserveCapacity(flakes.count)
        for flake in flakes where flake.depth < nearDepth { instances.append(FlakeInstance(flake)) }
        let nearStart = instances.count
        for flake in flakes where flake.depth >= nearDepth { instances.append(FlakeInstance(flake)) }
        return nearStart
    }
}
