import AppKit
import Metal
import Testing
@testable import XmasTime

private let a = ScreenGeometry(displayID: 1, frame: CGRect(x: 0, y: 0, width: 1512, height: 982), visibleFrame: CGRect(x: 0, y: 70, width: 1512, height: 875), scale: 2)

@Test func overlayWindowIsTransparentAndClickThrough() {
    let window = OverlayWindow(geometry: a, contentView: NSView())
    #expect(window.ignoresMouseEvents && !window.isOpaque && !window.hasShadow)
    #expect(window.backgroundColor == .clear && window.styleMask == .borderless)
    #expect(window.collectionBehavior.isSuperset(of: [.canJoinAllSpaces, .stationary, .ignoresCycle]))
    #expect(!window.collectionBehavior.contains(.fullScreenAuxiliary))
    #expect(!window.canBecomeKey && !window.canBecomeMain)
    #expect(!window.canHide)
    #expect(window.frame == a.overlayFrame)
}
@Test func overlayWindowComesAndGoesWithoutAnAnimation() {
    #expect(OverlayWindow(geometry: a, contentView: NSView()).animationBehavior == .none)
}
@Test func applySetsLevelAndNeverDims() {
    let window = OverlayWindow(geometry: a, contentView: NSView())
    window.apply(.aboveWindows)
    #expect(window.level == OverlayLayer.aboveWindows.windowLevel && window.alphaValue == 1)
    window.apply(.behindWindows)
    #expect(window.level == OverlayLayer.behindWindows.windowLevel && window.alphaValue == 1)
}

@Suite(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) struct OverlayWindowWithDevice {
    @Test func showingTheSnowPresentsAFrameWhileTransparentThenRuns() throws {
        let view = SnowView(geometry: a, renderer: try #require(SnowRenderer(device: MTLCreateSystemDefaultDevice())), seed: 1,
                            parameters: .moderate, screenCount: 1)
        let window = OverlayWindow(geometry: a, contentView: view)
        window.showSnow()
        #expect(window.isVisible && window.alphaValue == 1 && view.isRunning)
        #expect(view.immediateFrames == 1 && view.immediateFrameAlpha == 0)
        window.showSnow()                                  // already visible: left alone
        #expect(view.immediateFrames == 1)
        window.hideSnow()
        #expect(!window.isVisible && !view.isRunning)
    }
}
