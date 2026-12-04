import AppKit

/// The menu bar icon: a black template snowflake that the system tints for light and dark menu bars.
enum StatusIcon {
    static let side: CGFloat = 18

    /// The text beside the icon: nothing without a day count, otherwise the count after a space.
    static func title(dayCount: String) -> String {
        dayCount.isEmpty ? "" : " \(dayCount)"
    }

    static func image() -> NSImage {
        let scale = 2
        let pixels = Int(side) * scale
        let size = NSSize(width: side, height: side)
        let fallback = NSImage(size: size)
        fallback.isTemplate = true
        guard let context = CGContext(
            data: nil, width: pixels, height: pixels,
            bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return fallback }
        // Rendered eagerly on the calling thread: no deferred drawing handler is handed to AppKit.
        context.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
        SnowflakeDrawing.draw(in: context, center: CGPoint(x: side / 2, y: side / 2),
                              radius: 8, color: CGColor(gray: 0, alpha: 1))
        guard let cgImage = context.makeImage() else { return fallback }
        let image = NSImage(cgImage: cgImage, size: size)
        image.isTemplate = true
        return image
    }
}
