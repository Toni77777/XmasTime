import simd
import Testing
@testable import XmasTime

private let white = SIMD4<Float>(1, 1, 1, 1)
private func content(_ text: String, size: Float = 20, color: SIMD4<Float> = white, shadow: TextShadow? = nil) -> TextContent {
    TextContent(size: SIMD2(100, 40), lines: [TextLine(text: text, style: TextStyle(size: size, weight: 0.4, color: color), centerY: 20)], shadow: shadow)
}
private func alpha(_ b: TextBitmap, _ x: Int, _ y: Int) -> UInt8 { b.bytes[(y * b.width + x) * 4 + 3] }
private func lowestInkRow(_ b: TextBitmap) -> Int { (0..<b.height).last { y in (0..<b.width).contains { alpha(b, $0, y) > 40 } }! }

@Test func emptyBoxGivesEmptyBitmap() {
    let b = TextRaster.bitmap(for: TextContent(size: SIMD2(0, 10), lines: [], shadow: nil), scale: 2)
    #expect(b.width == 0 && b.height == 0 && b.bytes.isEmpty)
}
@Test func bitmapHasTheBoxSizeAtTheScale() {
    let b = TextRaster.bitmap(for: content("8888"), scale: 2)
    #expect(b.width == 200 && b.height == 80 && b.bytes.count == 200 * 80 * 4)
}
@Test func textIsDrawnInTheMiddleOfItsLine() {
    let b = TextRaster.bitmap(for: content("8888"), scale: 2)
    #expect((70..<130).contains { x in (28..<52).contains { y in alpha(b, x, y) > 200 } })
    #expect((0..<8).allSatisfy { y in (0..<200).allSatisfy { alpha(b, $0, y) == 0 } })
    #expect((72..<80).allSatisfy { y in (0..<200).allSatisfy { alpha(b, $0, y) == 0 } })
    #expect((0..<80).allSatisfy { y in (0..<8).allSatisfy { alpha(b, $0, y) == 0 } })
}
@Test func pixelsArePremultiplied() {
    let b = TextRaster.bitmap(for: content("8888", color: SIMD4(1, 0, 0, 0.5)), scale: 2)
    #expect(stride(from: 0, to: b.bytes.count, by: 4).allSatisfy { i in b.bytes[i] <= 1 && b.bytes[i + 1] <= 1 && b.bytes[i + 2] <= b.bytes[i + 3] && b.bytes[i + 3] <= 130 })
}
@Test func longLinesShrinkToFit() {
    let long = TextLine(text: String(repeating: "W", count: 8), style: TextStyle(size: 20, weight: 0.4, color: white), centerY: 20)
    let fitted = TextRaster.fittedSize(of: long, width: 60)
    #expect(fitted < 20 && fitted >= 5)
    #expect(TextRaster.fittedSize(of: TextLine(text: "1", style: long.style, centerY: 20), width: 60) == 20)
    let b = TextRaster.bitmap(for: TextContent(size: SIMD2(60, 40), lines: [long], shadow: nil), scale: 2)
    #expect((0..<b.height).allSatisfy { alpha(b, 0, $0) == 0 && alpha(b, b.width - 1, $0) == 0 })
}
@Test func shadowLiesBelowTheText() {
    let plain = TextRaster.bitmap(for: content("8888"), scale: 2)
    let shaded = TextRaster.bitmap(for: content("8888", shadow: TextShadow(color: SIMD4(0, 0, 0, 1), offsetY: 3)), scale: 2)
    #expect(abs(lowestInkRow(shaded) - lowestInkRow(plain) - 6) <= 2)
}
@Test func cornersTurnWithTheLabel() {
    var label = TextLabel(content: TextContent(size: SIMD2(20, 10), lines: [], shadow: nil), center: SIMD2(100, 100), angle: 0, opacity: 1)
    #expect(label.corners == [SIMD2(90, 95), SIMD2(110, 95), SIMD2(110, 105), SIMD2(90, 105)])
    label.angle = .pi / 2
    #expect(simd_distance(label.corners[0], SIMD2(105, 90)) < 0.001 && simd_distance(label.corners[2], SIMD2(95, 110)) < 0.001)
}
@Test func theQuadHasTheTurnedCornersTextureCoordinatesAndOpacity() {
    let label = TextLabel(content: TextContent(size: SIMD2(20, 10), lines: [], shadow: nil), center: SIMD2(100, 100), angle: .pi / 6, opacity: 0.5)
    let c = label.corners
    var vertices: [TextVertex] = []
    TextVertex.setQuad(&vertices, for: label)
    #expect(vertices.map(\.position) == [c[0], c[1], c[2], c[0], c[2], c[3]])
    #expect(vertices.map(\.texCoord) == [SIMD2(0, 0), SIMD2(1, 0), SIMD2(1, 1), SIMD2(0, 0), SIMD2(1, 1), SIMD2(0, 1)])
    #expect(vertices.allSatisfy { $0.opacity == 0.5 })
    TextVertex.setQuad(&vertices, for: label)
    #expect(vertices.count == 6)                       // a second call replaces, it does not append
}
@Test func oddSizesAndScalesGiveSafeBitmaps() {
    ([.nan, .infinity, -1, 0] as [Float]).forEach { scale in
        let b = TextRaster.bitmap(for: content("8888"), scale: scale)
        #expect(b.width == 0 && b.height == 0 && b.bytes.isEmpty)
    }
    #expect(TextRaster.bitmap(for: TextContent(size: SIMD2(.nan, 40), lines: [], shadow: nil), scale: 2).width == 0)
    let huge = TextRaster.bitmap(for: content("8888"), scale: 1e9)
    #expect(huge.width == 4096 && huge.height == 1639 && huge.bytes.count == 4096 * 1639 * 4)
    let fractional = TextRaster.bitmap(for: TextContent(size: SIMD2(100.4, 40.2), lines: [], shadow: nil), scale: 1)
    #expect(fractional.width == 101 && fractional.height == 41)
    #expect(TextRaster.fittedSize(of: TextLine(text: "1", style: TextStyle(size: -5, weight: 0.4, color: white), centerY: 0), width: 60) == 0)
}
@Test func accentsAndCyrillicMarksAreDrawn() {
    [("ў", "у"), ("ё", "е"), ("ł", "l"), ("ę", "e"), ("ã", "a"), ("ç", "c")].forEach { marked, bare in
        #expect(TextRaster.bitmap(for: content(marked), scale: 2).bytes != TextRaster.bitmap(for: content(bare), scale: 2).bytes, "\(marked)")
    }
}
@Test func bitmapBytesAreBGRA() {
    let b = TextRaster.bitmap(for: content("8888", size: 30, color: SIMD4(1, 0, 0, 1)), scale: 2)
    let opaque = stride(from: 0, to: b.bytes.count, by: 4).first { b.bytes[$0 + 3] == 255 }!
    #expect(Array(b.bytes[opaque..<opaque + 4]) == [0, 0, 255, 255])
}
@Test func aClampedBitmapKeepsTheBoxShape() {
    let b = TextRaster.bitmap(for: content("8888"), scale: 50)          // 100 x 40 points: 5000 x 2000 would exceed 4096
    #expect(b.width == 4096 && b.height == 1639)
    let ink = (0..<b.height).filter { y in stride(from: 0, to: b.width, by: 8).contains { alpha(b, $0, y) > 40 } }
    #expect(abs(Float(ink.first! + ink.last!) / 2 - Float(b.height) / 2) < Float(b.height) * 0.08)   // the text sits in the vertical middle
}
