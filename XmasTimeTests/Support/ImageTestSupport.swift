import AppKit

struct RGBA: Equatable {
    var r: Double
    var g: Double
    var b: Double
    var a: Double
}

/// Straight (not premultiplied) sRGB pixels of an image drawn at `side` x `side`; y counts rows from the top.
struct PixelGrid {
    let side: Int
    fileprivate let bytes: [UInt8]

    subscript(x: Int, y: Int) -> RGBA {
        let offset = (y * side + x) * 4
        let alpha = Double(bytes[offset + 3]) / 255
        guard alpha > 0 else { return RGBA(r: 0, g: 0, b: 0, a: 0) }
        func channel(_ index: Int) -> Double { min(1, Double(bytes[offset + index]) / 255 / alpha) }
        return RGBA(r: channel(0), g: channel(1), b: channel(2), a: alpha)
    }

    /// The largest (r + g + b) / 3 in the square of `radius` pixels around (x, y).
    func brightest(aroundX x: Int, y: Int, radius: Int) -> Double {
        var best = 0.0
        (max(0, y - radius)...min(side - 1, y + radius)).forEach { row in
            (max(0, x - radius)...min(side - 1, x + radius)).forEach { column in
                let pixel = self[column, row]
                best = max(best, (pixel.r + pixel.g + pixel.b) / 3)
            }
        }
        return best
    }
}

/// Draws the image into an 8-bit sRGB premultipliedLast context, under the light appearance.
func pixels(of image: NSImage, side: Int) -> PixelGrid {
    var bytes = [UInt8](repeating: 0, count: side * side * 4)
    bytes.withUnsafeMutableBytes { buffer in
        let context = CGContext(
            data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.translateBy(x: 0, y: CGFloat(side))
        context.scaleBy(x: 1, y: -1)
        let graphics = NSGraphicsContext(cgContext: context, flipped: true)
        NSAppearance(named: .aqua)!.performAsCurrentDrawingAppearance {
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = graphics
            image.draw(in: NSRect(x: 0, y: 0, width: side, height: side))
            NSGraphicsContext.restoreGraphicsState()
        }
    }
    return PixelGrid(side: side, bytes: bytes)
}
