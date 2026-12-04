import AppKit

/// A borderless, transparent, click-through window that covers one screen from its bottom edge up to the menu bar on every Space.
final class OverlayWindow: NSWindow {
    init(geometry: ScreenGeometry, contentView: NSView) {
        super.init(contentRect: geometry.overlayFrame, styleMask: .borderless, backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        isReleasedWhenClosed = false
        isExcludedFromWindowsMenu = true
        // Hide and Hide Others must not remove the snow while the app is switched on.
        canHide = false
        // Ordered in and out at once: a fade still running after `orderOut` must not outlast a following show.
        animationBehavior = .none
        self.contentView = contentView
        setFrame(geometry.overlayFrame, display: false)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// The window sits exactly on `overlayFrame`, so the system must never move it.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }

    /// The snow view this window shows, when its content is one.
    var snowView: SnowView? { contentView as? SnowView }

    func apply(_ layer: OverlayLayer) {
        level = layer.windowLevel
    }
}

extension OverlayWindow {
    /// The one way the window becomes visible, and the only writer of `alphaValue` (the reveal and `applyLayer` change
    /// the level and never dim). The window is ordered in while transparent, its view presents one frame drawn with a
    /// zero step, and only then does the window turn opaque and the view run on from that frame: a Metal view paused
    /// and resumed would otherwise show a stale or empty layer for a moment, which the scene shows as a blink. A view
    /// runs exactly while its window is shown, also while the window is covered or on another Space. A window already
    /// visible is left alone.
    func showSnow() {
        guard !isVisible else { return }
        alphaValue = 0
        orderFrontRegardless()
        snowView?.presentNow()
        alphaValue = 1
        snowView?.isRunning = true
    }

    /// Orders the window out and pauses its view, whose clock stands still until the window is shown again.
    func hideSnow() {
        orderOut(nil)
        snowView?.isRunning = false
    }
}
