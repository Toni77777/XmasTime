import CoreGraphics
import Foundation
import simd
import Testing
@testable import XmasTime

private func triangleArea(_ t: [SIMD2<Float>]) -> Float {
    stride(from: 0, to: t.count, by: 3).reduce(0) { sum, i in
        sum + abs((t[i + 1].x - t[i].x) * (t[i + 2].y - t[i].y) - (t[i + 2].x - t[i].x) * (t[i + 1].y - t[i].y)) / 2
    }
}
private let square: [SIMD2<Float>] = [SIMD2(0, 0), SIMD2(10, 0), SIMD2(10, 10), SIMD2(0, 10)]
private let ell: [SIMD2<Float>] = [SIMD2(0, 0), SIMD2(10, 0), SIMD2(10, 5), SIMD2(5, 5), SIMD2(5, 10), SIMD2(0, 10)]   // area 75

@Test func squareTriangulatesToItsArea() {
    let t = ShapeMesh.triangulate(square)
    #expect(t.count == 6 && abs(triangleArea(t) - 100) < 0.001 && ShapeMesh.area(of: square) == 100)
}
@Test func bothWindingsWork() { #expect(abs(triangleArea(ShapeMesh.triangulate(square.reversed())) - 100) < 0.001) }
@Test func concavePolygonKeepsItsArea() {
    let t = ShapeMesh.triangulate(ell)
    #expect(t.count == 12 && abs(triangleArea(t) - 75) < 0.001)
    stride(from: 0, to: t.count, by: 3).forEach { i in                 // no triangle fills the missing corner
        let c = (t[i] + t[i + 1] + t[i + 2]) / 3
        #expect(!(c.x > 5 && c.y > 5))
    }
}
@Test func starTriangulates() {
    let star = (0..<10).map { k -> SIMD2<Float> in
        let a = Float(k) * .pi / 5, r: Float = k % 2 == 0 ? 12 : 5.2
        return SIMD2(cos(a) * r, sin(a) * r)
    }
    let t = ShapeMesh.triangulate(star)
    #expect(t.count == 24 && abs(triangleArea(t) - ShapeMesh.area(of: star)) < 0.01)
}
@Test func degeneratePolygonsGiveNothing() {
    #expect(ShapeMesh.triangulate([SIMD2(0, 0), SIMD2(1, 1)]).isEmpty)
    #expect(ShapeMesh.triangulate([SIMD2(0, 0), SIMD2(5, 5), SIMD2(10, 10)]).isEmpty)
    #expect(ShapeMesh.fill([], paint: .solid(.rgb(0xFFFFFF))).isEmpty)
}
@Test func collinearPointsAreIgnored() {
    let withExtra: [SIMD2<Float>] = [SIMD2(0, 0), SIMD2(5, 0), SIMD2(10, 0), SIMD2(10, 10), SIMD2(0, 10)]
    #expect(abs(triangleArea(ShapeMesh.triangulate(withExtra)) - 100) < 0.001)
}
@Test func pathsAreFlattenedIntoPolygons() {
    let polygons = ShapeMesh.polygons(from: CGPath(ellipseIn: CGRect(x: 0, y: 0, width: 20, height: 10), transform: nil))
    #expect(polygons.count == 1 && polygons[0].count >= 16)
    #expect(polygons[0].allSatisfy { abs(pow(($0.x - 10) / 10, 2) + pow(($0.y - 5) / 5, 2) - 1) < 0.08 })
    #expect(abs(ShapeMesh.area(of: polygons[0]) - .pi * 50) < .pi * 50 * 0.02)
    let two = CGMutablePath(); two.addRect(CGRect(x: 0, y: 0, width: 4, height: 4)); two.addRect(CGRect(x: 10, y: 0, width: 4, height: 4))
    #expect(ShapeMesh.polygons(from: two).count == 2)
}
@Test func fillAddsASoftEdge() {
    let v = ShapeMesh.fill(square, paint: .solid(.rgb(0xFF0000)))
    #expect(v.count == 3 * 2 + 6 * 4)
    #expect(v.prefix(6).allSatisfy { $0.coverage == 1 })
    let rim = v.filter { $0.coverage == 0 }
    #expect(rim.count == 12)                                         // each edge's outer side appears in two triangles: three rim vertices per edge
    #expect(rim.allSatisfy { ($0.position.x < 0 || $0.position.x > 10) && ($0.position.y < 0 || $0.position.y > 10) })
    #expect(v.allSatisfy { $0.position.x >= -1.001 && $0.position.x <= 11.001 && $0.position.y >= -1.001 && $0.position.y <= 11.001 })
}
@Test func paintIsEncodedPremultiplied() {
    let solid = ShapeMesh.fill(square, paint: .solid(SIMD4(1, 0, 0, 0.5)))[0]
    #expect(solid.kind == 0 && solid.colorA == SIMD4(0.5, 0, 0, 0.5) && solid.colorB == solid.colorA && solid.geometry == .zero)
    let linear = ShapeMesh.fill(square, paint: .linear(from: SIMD2(0, 0), to: SIMD2(0, 10), start: .rgb(0x000000), end: .rgb(0xFFFFFF)))[0]
    #expect(linear.kind == 1 && linear.geometry == SIMD4(0, 0, 0, 10) && linear.colorB == SIMD4(1, 1, 1, 1))
    let radial = ShapeMesh.fill(square, paint: .radial(center: SIMD2(5, 5), radius: 7, inner: .rgb(0xFFFFFF), outer: .rgb(0x0000FF, alpha: 0)))[0]
    #expect(radial.kind == 2 && radial.geometry == SIMD4(5, 5, 7, 0) && radial.colorB == .zero)
    #expect(MemoryLayout<ShapeVertex>.stride == 64)
}
@Test func strokeCoversItsWidthWithRoundCaps() {
    let v = ShapeMesh.stroke([SIMD2(0, 0), SIMD2(10, 0)], width: 4, paint: .solid(.rgb(0x000000)))
    #expect(!v.isEmpty)
    #expect(v.map(\.position.y).max()! <= 3.001 && v.map(\.position.y).min()! >= -3.001)
    #expect(v.map(\.position.x).min()! < -1.5 && v.map(\.position.x).max()! > 11.5)          // caps reach past the ends
    #expect(v.contains { $0.coverage == 1 && abs($0.position.y - 2) < 0.001 })
    #expect(ShapeMesh.stroke([SIMD2(0, 0)], width: 4, paint: .solid(.rgb(0x000000))).isEmpty == false)   // a single point is a dot
    #expect(ShapeMesh.stroke([], width: 4, paint: .solid(.rgb(0x000000))).isEmpty)
}
@Test func curveAndEllipseHelpers() {
    let c = ShapeMesh.curve(from: SIMD2(0, 0), control: SIMD2(10, 20), to: SIMD2(20, 0))
    #expect(c.count == 13 && c.first == SIMD2(0, 0) && c.last == SIMD2(20, 0) && c[6] == SIMD2(10, 10))
    let e = ShapeMesh.ellipse(center: SIMD2(5, 5), radii: SIMD2(4, 2))
    #expect(e.count == 24 && e.allSatisfy { abs(pow(($0.x - 5) / 4, 2) + pow(($0.y - 5) / 2, 2) - 1) < 0.001 })
}
@Test func hexColours() {
    #expect(SIMD4<Float>.rgb(0xFF8C2E) == SIMD4(1, 140.0 / 255, 46.0 / 255, 1))
    #expect(SIMD4<Float>.rgb(0x000000, alpha: 0.5).w == 0.5)
}

private func inside(_ p: SIMD2<Float>, _ polygon: [SIMD2<Float>]) -> Bool {
    var result = false
    polygon.indices.forEach { i in
        let a = polygon[i], b = polygon[(i + 1) % polygon.count]
        if (a.y > p.y) != (b.y > p.y), p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x { result.toggle() }
    }
    return result
}

private func distance(_ p: SIMD2<Float>, toOutlineOf polygon: [SIMD2<Float>]) -> Float {
    polygon.indices.map { i -> Float in
        let a = polygon[i], b = polygon[(i + 1) % polygon.count]
        let d = b - a
        let t = max(0, min(1, simd_dot(p - a, d) / simd_dot(d, d)))
        return simd_length(p - (a + d * t))
    }.min()!
}

@Test func nearDuplicatePointsDoNotFlipTheSoftEdge() {
    let circle = ShapeMesh.ellipse(center: .zero, radii: SIMD2(20, 20), segments: 40)
    let back = simd_normalize(circle[4] - circle[5])
    let outward = simd_normalize(circle[5])
    let angle = Float.pi / 6
    var ring = circle
    ring.insert(circle[5] + 0.0001 * (cos(angle) * back + sin(angle) * outward), at: 6)
    let v = ShapeMesh.fill(ring, paint: .solid(.rgb(0xFFFFFF)))
    #expect(v.count == 3 * 38 + 6 * 40)
    #expect(v.filter { $0.coverage == 0 }.allSatisfy { abs(simd_length($0.position) - 21) < 0.05 })
}
@Test func softEdgePointsOutwardForEveryWinding() {
    [ell, Array(ell.reversed())].forEach { polygon in
        let v = ShapeMesh.fill(polygon, paint: .solid(.rgb(0xFFFFFF)))
        #expect(v.filter { $0.coverage == 0 }.allSatisfy { !inside($0.position, polygon) })
        let edge = v.dropFirst(3 * (6 - 2))
        #expect(edge.filter { $0.coverage == 1 }.allSatisfy { distance($0.position, toOutlineOf: polygon) < 0.001 })
    }
}
@Test func collinearPointsDoNotChangeTheFill() {
    let withExtra: [SIMD2<Float>] = [SIMD2(0, 0), SIMD2(5, 0), SIMD2(10, 0), SIMD2(10, 10), SIMD2(0, 10)]
    #expect(ShapeMesh.fill(withExtra, paint: .solid(.rgb(0xFFFFFF))).count == 30)
    #expect(ShapeMesh.fill(square, paint: .solid(.rgb(0xFFFFFF))).count == 30)
}
@Test func flattenedArcsHaveNoTinyEdges() {
    let path = CGMutablePath()
    path.move(to: .zero)
    path.addArc(center: .zero, radius: 10, startAngle: 0, endAngle: .pi, clockwise: false)
    path.closeSubpath()
    let polygons = ShapeMesh.polygons(from: path)
    #expect(polygons.count == 1)
    let p = polygons[0]
    #expect(p.indices.allSatisfy { simd_length(p[($0 + 1) % p.count] - p[$0]) >= 0.001 })
}
@Test func zeroWidthStrokesDrawNothing() {
    [0, -2, Float.nan].forEach { width in
        #expect(ShapeMesh.stroke([SIMD2(0, 0), SIMD2(10, 0)], width: width, paint: .solid(.rgb(0x000000))).isEmpty)
    }
}

@Test func gentleTurnsGetNoDot() {
    let black = Paint.solid(.rgb(0x000000))
    let dot = 3 * 8 + 6 * 10, piece = 18
    let arc = ShapeMesh.curve(from: SIMD2(0, 0), control: SIMD2(50, 20), to: SIMD2(100, 0))             // 12 pieces, turning about 4 degrees at each point
    #expect(ShapeMesh.stroke(arc, width: 2, paint: black).count == 12 * piece + 2 * dot)
    let corner = [SIMD2<Float>(0, 0), SIMD2(10, 0), SIMD2(10, 10)]
    #expect(ShapeMesh.stroke(corner, width: 2, paint: black).count == 2 * piece + 3 * dot)             // a right angle keeps its dot
    let back = [SIMD2<Float>(0, 0), SIMD2(10, 0), SIMD2(0, 0.01)]
    #expect(ShapeMesh.stroke(back, width: 2, paint: black).count == 2 * piece + 3 * dot)               // a reversal keeps its dot
    #expect(ShapeMesh.stroke([SIMD2(0, 0), SIMD2(0, 0), SIMD2(10, 0)], width: 2, paint: black).count == piece + 2 * dot)   // a repeated point is one point
}
@Test func closedStrokesHaveNoEndDots() {
    let black = Paint.solid(.rgb(0x000000))
    let dot = 3 * 8 + 6 * 10, piece = 18
    let circle = ShapeMesh.ellipse(center: SIMD2(0, 0), radii: SIMD2(20, 20), segments: 32)
    #expect(ShapeMesh.stroke(circle, width: 1.4, paint: black, closed: true).count == 32 * piece)       // 32 pieces turning 11.25 degrees: no dots
    let box = [SIMD2<Float>(0, 0), SIMD2(10, 0), SIMD2(10, 10), SIMD2(0, 10)]
    #expect(ShapeMesh.stroke(box, width: 2, paint: black, closed: true).count == 4 * piece + 4 * dot)   // four pieces, a dot at each corner
    #expect(ShapeMesh.stroke(box + [box[0]], width: 2, paint: black, closed: true).count == 4 * piece + 4 * dot)   // a repeated first point changes nothing
}
@Test func fansHaveNoRim() {
    let paint = Paint.radial(center: SIMD2(5, 5), radius: 10, inner: .rgb(0xFFFFFF), outer: .rgb(0xFFFFFF, alpha: 0))
    let v = ShapeMesh.fan(center: SIMD2(5, 5), radius: 10, segments: 16, paint: paint)
    #expect(v.count == 3 * 16 && v.allSatisfy { $0.coverage == 1 && simd_distance($0.position, SIMD2(5, 5)) <= 10.001 })
    #expect(stride(from: 0, to: v.count, by: 3).allSatisfy { v[$0].position == SIMD2(5, 5) })
    #expect(ShapeMesh.fan(center: .zero, radius: 0, segments: 16, paint: paint).isEmpty)
    #expect(ShapeMesh.fan(center: .zero, radius: 5, segments: 2, paint: paint).isEmpty)
}
@Test func gentleTurnsMeetAtAMiter() {
    let black = Paint.solid(.rgb(0x000000))
    let line = [SIMD2<Float>(-20, 0), SIMD2(0, 0), SIMD2(20 * Float(cos(Double.pi / 6)), 20 * Float(sin(Double.pi / 6)))]   // a turn of 30 degrees at the origin
    let v = ShapeMesh.stroke(line, width: 4, paint: black)
    #expect(v.count == 2 * 18 + 2 * (3 * 8 + 6 * 10))                                     // two pieces and the two end dots
    let reach = 2 / Float(cos(Double.pi / 12))                                             // half the width over the cosine of half the turn
    let solid = v.filter { $0.coverage == 1 && simd_length($0.position) < 3 }
    #expect(!solid.isEmpty && solid.allSatisfy { abs(simd_length($0.position) - reach) < 0.001 })
    let rim = v.filter { $0.coverage == 0 && simd_length($0.position) < 4.5 }
    #expect(!rim.isEmpty && rim.allSatisfy { abs(simd_length($0.position) - reach * 1.5) < 0.001 })   // (half + fringe) over the same cosine
}
@Test func appendingFormsMatchTheReturningForms() {
    let red = Paint.solid(.rgb(0xFF0000))
    let lShape = [SIMD2<Float>(0, 0), SIMD2(10, 0), SIMD2(10, 5), SIMD2(5, 5), SIMD2(5, 10), SIMD2(0, 10)]
    let seed = ShapeMesh.fill(square, paint: red)
    var v = seed
    ShapeMesh.fill(lShape, paint: red, into: &v)
    ShapeMesh.stroke(lShape, width: 2, paint: red, closed: true, into: &v)
    ShapeMesh.fan(center: SIMD2(5, 5), radius: 4, segments: 12, paint: red, into: &v)
    #expect(v == seed + ShapeMesh.fill(lShape, paint: red) + ShapeMesh.stroke(lShape, width: 2, paint: red, closed: true)
        + ShapeMesh.fan(center: SIMD2(5, 5), radius: 4, segments: 12, paint: red))
}
@Test func convexRingsAreFannedAndStillCoverTheirArea() {
    let disc = ShapeMesh.ellipse(center: SIMD2(0, 0), radii: SIMD2(8, 5), segments: 20)
    let v = ShapeMesh.fill(disc, paint: .solid(.rgb(0xFFFFFF)))
    let interior = Array(v.prefix(3 * 18)).map(\.position)
    #expect(v.count == 3 * 18 + 6 * 20 && abs(triangleArea(interior) - ShapeMesh.area(of: disc)) < 0.01)
    #expect(stride(from: 0, to: interior.count, by: 3).allSatisfy { interior[$0] == interior[0] })       // a fan around one point
    let reversed = ShapeMesh.fill(Array(disc.reversed()), paint: .solid(.rgb(0xFFFFFF)))
    #expect(abs(triangleArea(Array(reversed.prefix(3 * 18)).map(\.position)) - ShapeMesh.area(of: disc)) < 0.01)
}
@Test func veryShortPiecesAreNotMitered() {
    let black = Paint.solid(.rgb(0x000000))
    let dot = 3 * 8 + 6 * 10, piece = 18
    let a = SIMD2<Float>(-20, 0), b = SIMD2<Float>(0, 0)
    let d1 = SIMD2<Float>(Float(cos(Double.pi / 9)), Float(sin(Double.pi / 9)))                // turned 20 degrees
    let d2 = SIMD2<Float>(Float(cos(2 * Double.pi / 9)), Float(sin(2 * Double.pi / 9)))        // and 20 more
    let short = [a, b, b + d1 * 0.3, b + d1 * 0.3 + d2 * 20]                                    // a piece of 0.3 between two turns: too short for a miter at this width
    #expect(ShapeMesh.stroke(short, width: 3, paint: black).count == 3 * piece + 4 * dot)
    let long = [a, b, b + d1 * 5, b + d1 * 5 + d2 * 20]
    #expect(ShapeMesh.stroke(long, width: 3, paint: black).count == 3 * piece + 2 * dot)       // long enough: both turns are mitered
    #expect(ShapeMesh.stroke([a, b], width: .infinity, paint: black).isEmpty)
}
@Test func runsOfCollinearPointsAreRemoved() {
    let ring = [SIMD2<Float>(0, 0), SIMD2(2, 0), SIMD2(4, 0), SIMD2(6, 0), SIMD2(10, 0), SIMD2(10, 4), SIMD2(10, 10),
                SIMD2(5, 10), SIMD2(0, 10), SIMD2(0, 5)]
    #expect(ShapeMesh.fill(ring, paint: .solid(.rgb(0xFFFFFF))).count == 3 * 2 + 6 * 4)
}
@Test func ellipsePointsAreTheSameWithAndWithoutATable() {
    [8, 10, 16, 24, 32, 7].forEach { segments in
        let e = ShapeMesh.ellipse(center: SIMD2(3, 4), radii: SIMD2(5, 2), segments: segments)
        #expect(e.count == segments)
        (0..<segments).forEach { k in
            let angle = 2 * Float.pi * Float(k) / Float(segments)
            #expect(e[k] == SIMD2<Float>(3, 4) + SIMD2<Float>(cos(angle) * 5, sin(angle) * 2))
        }
    }
}

@Test func mirroringFlipsPositionsAndPaints() {
    var v = ShapeMesh.fill([SIMD2<Float>(10, 0), SIMD2(20, 0), SIMD2(20, 5)], paint: .linear(from: SIMD2(10, 0), to: SIMD2(20, 0), start: .rgb(0), end: .rgb(0xFFFFFF)))
    v += ShapeMesh.fill([SIMD2<Float>(0, 0), SIMD2(4, 0), SIMD2(4, 4)], paint: .radial(center: SIMD2(30, 2), radius: 3, inner: .rgb(0), outer: .rgb(0)))
    let original = v, firstRadial = v.firstIndex { $0.kind == 2 }!
    ShapeVertex.mirror(&v, from: firstRadial, width: 100)
    #expect(Array(v[..<firstRadial]) == Array(original[..<firstRadial]))
    #expect(v[firstRadial...].allSatisfy { $0.geometry.x == 70 } && v[firstRadial].position.x == 100 - original[firstRadial].position.x)
    ShapeVertex.mirror(&v, from: 0, width: 100)
    #expect(v[0].geometry.x == 90 && v[0].geometry.z == 80)
}
@Test func streaksHaveNoEndDots() {
    let white = Paint.solid(.rgb(0xFFFFFF))
    let v = ShapeMesh.streak(from: SIMD2(0, 0), to: SIMD2(10, 0), width: 2, paint: white)
    #expect(v.count == 18 && v.map(\.position.x).min()! >= -0.001 && v.map(\.position.x).max()! <= 10.001)
    #expect(ShapeMesh.streak(from: SIMD2(1, 1), to: SIMD2(1, 1), width: 2, paint: white).isEmpty)
    #expect(ShapeMesh.streak(from: SIMD2(0, 0), to: SIMD2(10, 0), width: 0, paint: white).isEmpty)
    var appended = [v[0]]; ShapeMesh.streak(from: SIMD2(0, 0), to: SIMD2(10, 0), width: 2, paint: white, into: &appended)
    #expect(appended == [v[0]] + v)
}
@Test func placingMovesGradientsAndRecolouringFlattensThem() {
    let radial = ShapeMesh.fill([SIMD2(-2, -2), SIMD2(2, -2), SIMD2(2, 2), SIMD2(-2, 2)],
                                paint: .radial(center: SIMD2(0, -1), radius: 3, inner: .rgb(0xFFFFFF), outer: .rgb(0x000000)))
    var moved: [ShapeVertex] = []; ShapeVertex.append(radial, movedBy: SIMD2(10, 20), into: &moved)
    #expect(moved.count == radial.count && moved.allSatisfy { $0.geometry.x == 10 && $0.geometry.y == 19 && $0.geometry.z == 3 })
    var flipped: [ShapeVertex] = []; ShapeVertex.append(radial, movedBy: SIMD2(10, 20), flipped: true, color: SIMD4(1, 0, 0, 0.5), into: &flipped)
    #expect(flipped.count == radial.count && flipped.allSatisfy { $0.kind == 0 && $0.colorA == SIMD4(0.5, 0, 0, 0.5) && $0.colorB == $0.colorA && $0.geometry == .zero })
    #expect(zip(radial, flipped).allSatisfy { $1.position == SIMD2(10 + $0.position.x, 20 - $0.position.y) })
}
