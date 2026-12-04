import CoreGraphics
import Foundation
import simd

/// A theme figure tessellated once for one unit, about its anchor; only its snow is built when it is placed, since the
/// snow follows the cap. Points, y grows downward.
nonisolated struct FigureMesh {
    /// One layer's shapes as vertices about the anchor, with the angle its snow is turned by.
    private struct Layer {
        var angle: Float
        var vertices: [ShapeVertex]
        var snow: [SnowPlace]
    }

    /// Points per unit.
    let unit: Float
    private let layers: [Layer]

    /// Tessellates every shape for `unit` points per unit about the anchor. Nothing for a unit of 0 or less.
    init(_ figure: ThemeFigure, unit: Float) {
        self.unit = unit
        guard unit > 0 else {
            layers = []
            return
        }
        var built: [Layer] = []
        built.reserveCapacity(figure.layers.count)
        for layer in figure.layers {
            let transform = CGAffineTransform(rotationAngle: CGFloat(layer.angle)).scaledBy(x: CGFloat(unit), y: CGFloat(unit))
            var vertices: [ShapeVertex] = []
            for shape in layer.shapes {
                Self.tessellate(shape, transform: transform, unit: unit, into: &vertices)
            }
            built.append(Layer(angle: layer.angle, vertices: vertices, snow: layer.snow))
        }
        layers = built
    }

    /// Whether placing the figure adds nothing, whatever the cap.
    var isEmpty: Bool {
        layers.allSatisfy { $0.vertices.isEmpty && $0.snow.isEmpty }
    }

    /// Appends each layer moved to `anchor`, each followed by its snow for `capAmount`; outlined lumps use `snowOutline`.
    func append(at anchor: SIMD2<Float>, capAmount: Float, snowOutline: SIMD4<Float>, into out: inout [ShapeVertex]) {
        for layer in layers {
            ShapeVertex.append(layer.vertices, movedBy: anchor, into: &out)
            guard !layer.snow.isEmpty else { continue }
            let frame = ScenePaths.frame(origin: anchor, angle: layer.angle)
            for place in layer.snow {
                appendSnow(place, in: frame, capAmount: capAmount, snowOutline: snowOutline, into: &out)
            }
        }
    }

    private func appendSnow(_ place: SnowPlace, in frame: CGAffineTransform, capAmount: Float, snowOutline: SIMD4<Float>,
                            into out: inout [ShapeVertex]) {
        let u = unit
        let white = Paint.solid(.rgb(0xFFFFFF))
        switch place {
        case .lump(let x, let y, let width, let height, let outlined):
            if outlined {
                ScenePaths.snowLump(x: x * u, y: y * u, width: width * u, height: capAmount * height * u, outlineWidth: u,
                                    color: snowOutline, in: frame, into: &out)
            } else if capAmount > 0.02,
                      let lump = SnowCap.lump(x: x * u, y: y * u, width: width * u, height: capAmount * height * u),
                      let placed = lump.copy(using: [frame]) {
                ShapeMesh.fill(placed, paint: white, into: &out)
            }
        case .ridge(let from, let control, let to, let reach, let thickness, let inward):
            guard capAmount > 0.02 else { return }
            var outer: [SIMD2<Float>] = [], inner: [SIMD2<Float>] = []
            outer.reserveCapacity(11)
            inner.reserveCapacity(11)
            for k in 0...10 {
                let s = Float(k) / 10
                let q = reach * s, r = 1 - q
                let p = ((r * r) * from + (2 * r * q) * control + (q * q) * to) * u
                outer.append(Self.point(p, by: frame))
                inner.append(Self.point(p + inward * (thickness * capAmount * sin(Float.pi * s) * u), by: frame))
            }
            ShapeMesh.fill(outer + inner.reversed(), paint: white, into: &out)
        }
    }

    /// Appends one shape scaled and turned by `transform`, its widths and radii scaled by `unit`.
    private static func tessellate(_ shape: ThemeShape, transform: CGAffineTransform, unit: Float,
                                   into out: inout [ShapeVertex]) {
        switch shape {
        case .fill(let path, let paint, let outline):
            guard let placed = path.copy(using: [transform]) else { return }
            let paint = transformed(paint, by: transform, unit: unit)
            guard let outline else {
                ShapeMesh.fill(placed, paint: paint, into: &out)
                return
            }
            for ring in ShapeMesh.polygons(from: placed) {
                ShapeMesh.fill(ring, paint: paint, into: &out)
                ScenePaths.closedStroke(ring, width: outline.width * unit, color: outline.color, into: &out)
            }
        case .stroke(let points, let width, let paint, let closed):
            var placed: [SIMD2<Float>] = []
            placed.reserveCapacity(points.count)
            for p in points {
                placed.append(point(p, by: transform))
            }
            ShapeMesh.stroke(placed, width: width * unit, paint: transformed(paint, by: transform, unit: unit),
                             closed: closed, into: &out)
        }
    }

    /// The paint with its points moved by `transform` and its radius scaled by `unit`.
    private static func transformed(_ paint: Paint, by transform: CGAffineTransform, unit: Float) -> Paint {
        switch paint {
        case .solid:
            paint
        case .linear(let from, let to, let start, let end):
            .linear(from: point(from, by: transform), to: point(to, by: transform), start: start, end: end)
        case .radial(let center, let radius, let inner, let outer):
            .radial(center: point(center, by: transform), radius: radius * unit, inner: inner, outer: outer)
        }
    }

    private static func point(_ p: SIMD2<Float>, by transform: CGAffineTransform) -> SIMD2<Float> {
        let q = CGPoint(x: CGFloat(p.x), y: CGFloat(p.y)).applying(transform)
        return SIMD2(Float(q.x), Float(q.y))
    }
}
