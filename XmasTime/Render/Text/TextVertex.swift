import simd

/// One corner of a triangle of a label's quad. 24 bytes, same layout as `TextVertex` in Shaders.metal.
nonisolated struct TextVertex {
    /// Points, origin top-left.
    var position: SIMD2<Float>
    /// 0,0 at the texture's top-left, 1,1 at its bottom-right.
    var texCoord: SIMD2<Float>
    var opacity: Float

    /// Replaces `vertices` with the two triangles that stretch the label's whole texture over its corners.
    static func setQuad(_ vertices: inout [TextVertex], for label: TextLabel) {
        let (topLeft, topRight, bottomRight, bottomLeft) = label.cornerPoints
        let opacity = label.opacity
        /// A corner of the quad with its texture coordinate: 0,0 at the texture's top-left, 1,1 at its bottom-right.
        func vertex(_ position: SIMD2<Float>, _ texCoord: SIMD2<Float>) -> TextVertex {
            TextVertex(position: position, texCoord: texCoord, opacity: opacity)
        }
        vertices.removeAll(keepingCapacity: true)
        vertices.append(vertex(topLeft, SIMD2(0, 0)))
        vertices.append(vertex(topRight, SIMD2(1, 0)))
        vertices.append(vertex(bottomRight, SIMD2(1, 1)))
        vertices.append(vertex(topLeft, SIMD2(0, 0)))
        vertices.append(vertex(bottomRight, SIMD2(1, 1)))
        vertices.append(vertex(bottomLeft, SIMD2(0, 1)))
    }
}
