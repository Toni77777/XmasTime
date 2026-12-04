import simd

/// One vertex of a filled figure. 64 bytes, same layout as the struct in Shaders.metal.
nonisolated struct ShapeVertex: Equatable {
    /// Points, origin top-left.
    var position: SIMD2<Float>
    /// 1 on the shape, 0 on the outer rim of its soft edge.
    var coverage: Float
    /// 0 solid, 1 linear, 2 radial.
    var kind: Float
    /// Premultiplied: the solid colour, the linear start, the radial inner.
    var colorA: SIMD4<Float>
    /// Premultiplied: the linear end, the radial outer; equal to `colorA` for solid.
    var colorB: SIMD4<Float>
    /// Linear: from.x, from.y, to.x, to.y. Radial: center.x, center.y, radius, 0. Solid: zero.
    var geometry: SIMD4<Float>

    init(position: SIMD2<Float>, coverage: Float, paint: Paint) {
        self.position = position
        self.coverage = coverage
        func premultiplied(_ c: SIMD4<Float>) -> SIMD4<Float> {
            SIMD4<Float>(SIMD3<Float>(c.x, c.y, c.z) * c.w, c.w)
        }
        switch paint {
        case .solid(let color):
            kind = 0
            colorA = premultiplied(color)
            colorB = colorA
            geometry = .zero
        case .linear(let from, let to, let start, let end):
            kind = 1
            colorA = premultiplied(start)
            colorB = premultiplied(end)
            geometry = SIMD4<Float>(from.x, from.y, to.x, to.y)
        case .radial(let center, let radius, let inner, let outer):
            kind = 2
            colorA = premultiplied(inner)
            colorB = premultiplied(outer)
            geometry = SIMD4<Float>(center.x, center.y, radius, 0)
        }
    }
}

nonisolated extension ShapeVertex {
    /// Flips `vertices[start...]` about x = width / 2: positions, a linear paint's two x values, a radial paint's centre x.
    static func mirror(_ vertices: inout [ShapeVertex], from start: Int, width: Float) {
        guard start >= 0, start < vertices.count else { return }
        for i in start..<vertices.count {
            vertices[i].position.x = width - vertices[i].position.x
            if vertices[i].kind == 1 {
                vertices[i].geometry.x = width - vertices[i].geometry.x
                vertices[i].geometry.z = width - vertices[i].geometry.z
            } else if vertices[i].kind == 2 {
                vertices[i].geometry.x = width - vertices[i].geometry.x
            }
        }
    }

    /// Appends `mesh` moved by `offset`: the positions, a linear paint's two points and a radial paint's centre.
    static func append(_ mesh: [ShapeVertex], movedBy offset: SIMD2<Float>, into out: inout [ShapeVertex]) {
        ShapeMesh.reserve(mesh.count, in: &out)
        let both = SIMD4<Float>(offset.x, offset.y, offset.x, offset.y)
        for var v in mesh {
            v.position += offset
            if v.kind == 1 {
                v.geometry += both
            } else if v.kind == 2 {
                v.geometry.x += offset.x
                v.geometry.y += offset.y
            }
            out.append(v)
        }
    }

    /// Appends `mesh` flipped top to bottom about its origin when `flipped`, moved by `offset`, every vertex painted the solid
    /// `color` (straight RGBA).
    static func append(_ mesh: [ShapeVertex], movedBy offset: SIMD2<Float>, flipped: Bool, color: SIMD4<Float>,
                       into out: inout [ShapeVertex]) {
        ShapeMesh.reserve(mesh.count, in: &out)
        var painted = ShapeVertex(position: .zero, coverage: 1, paint: .solid(color))
        let ySign: Float = flipped ? -1 : 1
        for v in mesh {
            painted.position = SIMD2(offset.x + v.position.x, offset.y + ySign * v.position.y)
            painted.coverage = v.coverage
            out.append(painted)
        }
    }
}
