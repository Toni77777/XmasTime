import simd

/// One vertex of the drift mesh. Same 32-byte layout as `DriftVertex` in Shaders.metal.
nonisolated struct DriftVertex: Equatable {
    /// Points, origin top-left.
    var position: SIMD2<Float>
    /// Premultiplied RGBA.
    var color: SIMD4<Float>
}

/// Builds the triangles that draw the settled snow: a white body that cools toward the bottom
/// of the screen and a soft tinted edge above the surface.
nonisolated enum DriftMesh {
    /// Tinted band above the surface, points.
    static let fringe: Float = 1.5
    /// Where the fringe has faded to nothing, points above the surface.
    static let fade: Float = 4

    private static let baseColor = SIMD4<Float>(211.0 / 255, 224.0 / 255, 243.0 / 255, 1)
    private static let surfaceColor = SIMD4<Float>(1, 1, 1, 1)
    private static let shadowColor = SIMD3<Float>(70.0 / 255, 105.0 / 255, 160.0 / 255)

    /// A triangle list. Empty when the shape has fewer than two columns or no height above zero.
    static func vertices(for shape: DriftShape, viewportHeight: Float, shadowStrength: Float) -> [DriftVertex] {
        var vertices: [DriftVertex] = []
        append(shape, viewportHeight: viewportHeight, shadowStrength: shadowStrength, into: &vertices)
        return vertices
    }

    /// The four levels of one column, from the bottom of the screen up.
    private struct Column {
        var bottom: DriftVertex
        var surface: DriftVertex
        var fringe: DriftVertex
        var edge: DriftVertex
    }

    /// Appends the triangle list `vertices(for:)` returns; appends nothing in the same cases.
    static func append(_ shape: DriftShape, viewportHeight: Float, shadowStrength: Float,
                       into vertices: inout [DriftVertex]) {
        let heights = shape.heights
        guard heights.count >= 2, heights.contains(where: { $0 > 0 }) else { return }

        let fringeColor = SIMD4<Float>(shadowColor * shadowStrength, shadowStrength)
        func column(_ i: Int) -> Column {
            let x = Float(i) * shape.columnWidth
            let top = shape.groundY - heights[i]
            let fringeLevel = DriftVertex(position: SIMD2(x, top - fringe), color: fringeColor)
            return Column(bottom: DriftVertex(position: SIMD2(x, viewportHeight), color: baseColor),
                          surface: DriftVertex(position: SIMD2(x, top), color: surfaceColor),
                          fringe: fringeLevel,
                          edge: DriftVertex(position: SIMD2(x, top - fade), color: .zero))
        }
        /// The two triangles between a lower and an upper level of two neighbouring columns.
        func band(_ lowerLeft: DriftVertex, _ upperLeft: DriftVertex, _ lowerRight: DriftVertex,
                  _ upperRight: DriftVertex) {
            vertices.append(lowerLeft)
            vertices.append(lowerRight)
            vertices.append(upperLeft)
            vertices.append(upperLeft)
            vertices.append(lowerRight)
            vertices.append(upperRight)
        }

        vertices.reserveCapacity(vertices.count + (heights.count - 1) * 18)
        var left = column(0)
        for i in 1..<heights.count {
            let right = column(i)
            band(left.bottom, left.surface, right.bottom, right.surface)
            band(left.surface, left.fringe, right.surface, right.fringe)
            band(left.fringe, left.edge, right.fringe, right.edge)
            left = right
        }
    }
}
