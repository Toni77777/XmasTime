import AppKit

/// What the Dock icon shows. `paused` adds the pause badge to the bright icon.
struct DockLook: Equatable {
    var enabled: Bool
    var paused: Bool
}

/// The Dock icon. While the snow is shown the Dock keeps the bundle's own icon; otherwise it shows that icon in grey, or
/// with an amber pause badge in the lower right while switched-on snow is paused.
enum DockIcon {
    /// The bundle's icon (light rendition), or the system's icon for the bundle.
    static func appIcon() -> NSImage {
        Bundle.main.image(forResource: "AppIcon") ?? NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)
    }

    /// `base` grey while not enabled; with the pause badge while enabled and paused; unchanged otherwise. Drawn eagerly
    /// into a `side`-pixel sRGB bitmap of `side` points, under the Aqua appearance.
    static func image(enabled: Bool, paused: Bool = false, base: NSImage = DockIcon.appIcon(), side: CGFloat = 512) -> NSImage {
        let pixels = max(1, Int(side.rounded()))
        let fallback = NSImage(size: NSSize(width: side, height: side))
        guard let context = bitmapContext(pixels: pixels, space: CGColorSpace(name: CGColorSpace.sRGB)!) else { return fallback }
        // Rendered eagerly on the calling thread: no deferred drawing handler is handed to AppKit.
        if enabled {
            draw(base, in: context, pixels: pixels)
            if paused { drawPauseBadge(in: context, side: CGFloat(pixels)) }
        } else {
            guard let gray = bitmapContext(pixels: pixels, space: CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)!)
            else { return fallback }
            draw(base, in: gray, pixels: pixels)
            guard let grayImage = gray.makeImage() else { return fallback }
            let square = CGRect(x: 0, y: 0, width: pixels, height: pixels)
            context.draw(grayImage, in: square)
            context.setBlendMode(.sourceAtop)
            context.setFillColor(hex(0x8C8C8C, alpha: 0.45))
            context.fill(square)
        }
        guard let cgImage = context.makeImage() else { return fallback }
        return NSImage(cgImage: cgImage, size: NSSize(width: side, height: side))
    }

    /// nil while enabled and not paused, so the Dock shows the bundle icon; otherwise `image(enabled:paused:)`.
    static func dockImage(for look: DockLook) -> NSImage? {
        look.enabled && !look.paused ? nil : image(enabled: look.enabled, paused: look.paused)
    }

    static func apply(_ look: DockLook) {
        NSApp.applicationIconImage = dockImage(for: look)
    }

    private static func bitmapContext(pixels: Int, space: CGColorSpace) -> CGContext? {
        CGContext(
            data: nil, width: pixels, height: pixels,
            bitsPerComponent: 8, bytesPerRow: 0,
            space: space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    }

    private static func draw(_ image: NSImage, in context: CGContext, pixels: Int) {
        let graphics = NSGraphicsContext(cgContext: context, flipped: false)
        NSAppearance(named: .aqua)!.performAsCurrentDrawingAppearance {
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = graphics
            image.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
            NSGraphicsContext.restoreGraphicsState()
        }
    }

    /// An amber disc with a white rim, which keeps it apart from a light or a dark Dock, and two white bars; it sits
    /// over the lower right corner of the rounded square.
    private static func drawPauseBadge(in context: CGContext, side: CGFloat) {
        let center = CGPoint(x: side * 0.75, y: side * 0.25), radius = side * 0.16
        let disc = CGRect(x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius)
        context.setFillColor(NSColor.white.cgColor)
        context.fillEllipse(in: disc.insetBy(dx: -side * 0.02, dy: -side * 0.02))     // the rim
        context.setFillColor(hex(0xF5A623))
        context.fillEllipse(in: disc)
        let barWidth = side * 0.035, barHeight = side * 0.12
        context.setFillColor(NSColor.white.cgColor)
        [-1.0, 1.0].forEach { direction in
            let x = center.x + direction * side * 0.05
            context.fill(CGRect(x: x - barWidth / 2, y: center.y - barHeight / 2, width: barWidth, height: barHeight))
        }
    }

    private static func hex(_ value: UInt32, alpha: CGFloat = 1) -> CGColor {
        CGColor(
            srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: alpha)
    }
}
