import simd

/// Three gifts that stand under the tree, drawn from the theme's gift figures.
nonisolated enum Gifts {
    static func middleX(_ i: Int, layout: SceneLayout, meshes: ThemeMeshes) -> Float {
        layout.treeX + (meshes.gifts[i].left + meshes.gifts[i].width / 2) * layout.unit
    }

    /// Appends the first `count` gifts, clamped to the three there are. Each stands 3 units into the snow under its middle.
    static func append(layout: SceneLayout, drift: Drift, count: Int, capAmount: Float, meshes: ThemeMeshes,
                       into out: inout [ShapeVertex]) {
        let u = layout.unit
        guard u > 0 else { return }
        for i in 0..<min(max(count, 0), meshes.gifts.count) {
            let gift = meshes.gifts[i]
            let corner = SIMD2(layout.treeX + gift.left * u,
                               layout.ground(at: middleX(i, layout: layout, meshes: meshes), drift: drift) + 3 * u)
            gift.mesh.append(at: corner, capAmount: capAmount, snowOutline: meshes.colors.snowOutline, into: &out)
        }
    }
}
