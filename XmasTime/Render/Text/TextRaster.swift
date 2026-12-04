import CoreGraphics
import CoreText
import simd

/// Premultiplied BGRA pixels, rows from the top.
nonisolated struct TextBitmap: Equatable {
    let width: Int
    let height: Int
    let bytes: [UInt8]
}

/// Draws text boxes into bitmaps with Core Text.
nonisolated enum TextRaster {
    /// Longest side of a bitmap, pixels.
    private static let maxSide: Float = 4096

    /// The box at `scale` pixels per point (sides rounded up to whole pixels, at most 4096), each line centred horizontally
    /// with its middle at `centerY`, the shadow (if any) drawn first. A box or scale that is not finite and above 0 gives a 0 x 0 bitmap.
    static func bitmap(for content: TextContent, scale: Float) -> TextBitmap {
        let wide = content.size.x * scale, high = content.size.y * scale
        guard wide.isFinite, high.isFinite, wide > 0, high > 0 else { return TextBitmap(width: 0, height: 0, bytes: []) }
        let drawScale = min(scale, maxSide / max(content.size.x, content.size.y))
        let width = Int(min((content.size.x * drawScale).rounded(.up), maxSide))
        let height = Int(min((content.size.y * drawScale).rounded(.up), maxSide))

        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        let info = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                                          bytesPerRow: width * 4, space: space, bitmapInfo: info) else { return false }
            context.translateBy(x: 0, y: CGFloat(height))
            context.scaleBy(x: CGFloat(drawScale), y: -CGFloat(drawScale))
            context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
            context.setShouldAntialias(true)
            context.setAllowsFontSmoothing(false)
            for line in content.lines {
                let size = fittedSize(of: line, width: content.size.x)
                guard size > 0 else { continue }
                if let shadow = content.shadow {
                    draw(line, size: size, color: shadow.color, dy: shadow.offsetY, boxWidth: content.size.x, in: context, space: space)
                }
            }
            for line in content.lines {
                let size = fittedSize(of: line, width: content.size.x)
                guard size > 0 else { continue }
                draw(line, size: size, color: line.style.color, dy: 0, boxWidth: content.size.x, in: context, space: space)
            }
            return true
        }
        guard drawn else { return TextBitmap(width: 0, height: 0, bytes: []) }
        return TextBitmap(width: width, height: height, bytes: bytes)
    }

    /// The line's style size, reduced (never below a quarter of it) until the line's typographic width fits `width`
    /// with 1 point to spare at each end. `bitmap` draws every line at its fitted size for the box's width.
    static func fittedSize(of line: TextLine, width: Float) -> Float {
        let full = line.style.size
        guard full.isFinite, full > 0 else { return 0 }
        let available = width.isFinite ? max(width - 2, 0) : 0
        let smallest = full * 0.25
        var size = full
        // Glyph widths are not exactly proportional to the size, so measure again after each step.
        for _ in 0..<12 {
            let natural = typographicWidth(of: line, size: size)
            if natural <= available || natural <= 0 { return size }
            if size <= smallest { break }
            size = max(smallest, size * available / natural * 0.99)
        }
        return max(smallest, size)
    }

    private static func draw(_ line: TextLine, size: Float, color: SIMD4<Float>, dy: Float, boxWidth: Float,
                             in context: CGContext, space: CGColorSpace) {
        let font = font(size: size, weight: line.style.weight)
        let cg = CGColor(colorSpace: space, components: [CGFloat(color.x), CGFloat(color.y), CGFloat(color.z), CGFloat(color.w)])!
        let attributes: [CFString: Any] = [kCTFontAttributeName: font, kCTForegroundColorAttributeName: cg]
        let ctLine = ctLine(line.text, attributes)
        let textWidth = CGFloat(CTLineGetTypographicBounds(ctLine, nil, nil, nil))
        let middle = (CTFontGetAscent(font) - CTFontGetDescent(font)) / 2
        context.textPosition = CGPoint(x: (CGFloat(boxWidth) - textWidth) / 2,
                                       y: CGFloat(line.centerY + dy) + middle)
        CTLineDraw(ctLine, context)
    }

    private static func ctLine(_ text: String, _ attributes: [CFString: Any]) -> CTLine {
        let string = CFAttributedStringCreate(nil, text as CFString, attributes as CFDictionary)!
        return CTLineCreateWithAttributedString(string)
    }

    private static func typographicWidth(of line: TextLine, size: Float) -> Float {
        let font = font(size: size, weight: line.style.weight)
        let ctLine = ctLine(line.text, [kCTFontAttributeName: font])
        return Float(CTLineGetTypographicBounds(ctLine, nil, nil, nil))
    }

    /// The system UI font at `weight`, with digits of equal width.
    static func font(size: Float, weight: Float) -> CTFont {
        let base = CTFontCreateUIFontForLanguage(.system, CGFloat(size), nil)
            ?? CTFontCreateWithName("Helvetica" as CFString, CGFloat(size), nil)
        let traits: [CFString: Any] = [kCTFontWeightTrait: CGFloat(weight)]
        let features: [[CFString: Any]] = [[
            kCTFontFeatureTypeIdentifierKey: kNumberSpacingType,
            kCTFontFeatureSelectorIdentifierKey: kMonospacedNumbersSelector
        ]]
        let attributes: [CFString: Any] = [
            kCTFontTraitsAttribute: traits,
            kCTFontFeatureSettingsAttribute: features
        ]
        let descriptor = CTFontCopyFontDescriptor(base)
        let adjusted = CTFontDescriptorCreateCopyWithAttributes(descriptor, attributes as CFDictionary)
        return CTFontCreateWithFontDescriptor(adjusted, CGFloat(size), nil)
    }
}
