import AppKit
import Testing
@testable import XmasTime

/// A 64-pixel stand-in for the app icon: a clear 4-pixel margin, a deep-blue ground and a white disc in the middle.
private func squareIcon() -> NSImage {
    let side = 64
    let context = CGContext(
        data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.setFillColor(CGColor(srgbRed: 0x1D / 255.0, green: 0x42 / 255.0, blue: 0x8F / 255.0, alpha: 1))
    context.fill(CGRect(x: 4, y: 4, width: 56, height: 56))
    context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
    context.fillEllipse(in: CGRect(x: 24, y: 24, width: 16, height: 16))
    return NSImage(cgImage: context.makeImage()!, size: NSSize(width: side, height: side))
}

@Test func theDockShowsTheBundleIconWhileItSnows() {
    #expect(DockIcon.dockImage(for: DockLook(enabled: true, paused: false)) == nil)
    #expect(DockIcon.dockImage(for: DockLook(enabled: false, paused: false)) != nil)
    #expect(DockIcon.dockImage(for: DockLook(enabled: true, paused: true)) != nil)
}

@Test func aDisabledIconIsTheAppIconInGrey() {
    let grid = pixels(of: DockIcon.image(enabled: false, base: squareIcon(), side: 64), side: 64)
    let ground = grid[12, 32], flake = grid[32, 32]
    #expect(abs(ground.r - ground.g) < 0.02 && abs(ground.g - ground.b) < 0.02 && ground.a > 0.99)
    #expect((0.38...0.56).contains(ground.r) && (0.76...0.90).contains(flake.r))
    #expect(grid[1, 1].a == 0)
}

@Test func aPausedIconWearsTheBadgeOverTheAppIcon() {
    let grid = pixels(of: DockIcon.image(enabled: true, paused: true, base: squareIcon(), side: 64), side: 64)
    #expect(grid[48, 48].r > 0.9 && (0.5...0.8).contains(grid[48, 48].g) && grid[48, 48].b < 0.3)
    #expect(grid[32, 32].r > 0.95 && grid[32, 32].b > 0.95 && grid[1, 1].a == 0)
}

@Test func pausingChangesNothingWhileTheSnowIsOff() {
    let grid = pixels(of: DockIcon.image(enabled: false, paused: true, base: squareIcon(), side: 64), side: 64)
    #expect(abs(grid[48, 48].r - grid[48, 48].b) < 0.02)
}

@Test func iconHasRequestedSize() {
    let image = DockIcon.image(enabled: false, base: squareIcon(), side: 128)
    #expect(image.size == NSSize(width: 128, height: 128))
    #expect(image.cgImage(forProposedRect: nil, context: nil, hints: nil)?.width == 128)       // pixels, whatever the screen's scale
}

@Test func theMenuBarIconIsATemplateSnowflake() {
    let image = StatusIcon.image()
    let grid = pixels(of: image, side: 36)
    #expect(image.isTemplate && image.size == NSSize(width: 18, height: 18))
    #expect(image.cgImage(forProposedRect: nil, context: nil, hints: nil)?.width == 36)         // pixels, whatever the screen's scale
    #expect(grid[18, 3].a > 0.5 && grid[18, 18].a > 0.5)          // the upper arm and the heart
    #expect(grid[25, 5].a == 0)                                     // between the upper arm's twigs and the next arm
    #expect(grid[0, 0].a == 0 && grid[35, 35].a == 0)
}

@Test func theMenuBarTitleIsTheDayCount() {
    #expect(StatusIcon.title(dayCount: "22") == " 22" && StatusIcon.title(dayCount: "") == "")
}
