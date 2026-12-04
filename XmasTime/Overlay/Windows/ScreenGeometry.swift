import AppKit

/// The parts of a screen the overlay needs, as plain values so plans can be computed and tested without screens.
nonisolated struct ScreenGeometry: Equatable {
    var displayID: UInt32
    var frame: CGRect            // AppKit global coordinates
    var visibleFrame: CGRect
    var scale: CGFloat
    /// The screen's top safe area inset, such as the height of a camera housing; 0 where there is none.
    var safeAreaTop: CGFloat

    /// Where the overlay window sits, in AppKit global coordinates: the width and x origin of the visible
    /// area, from the bottom edge of the screen (under the Dock) up to the menu bar or the top safe area,
    /// whichever reaches lower. The height is never negative.
    var overlayFrame: CGRect {
        let top = min(visibleFrame.maxY, frame.maxY - safeAreaTop)
        return CGRect(x: visibleFrame.minX, y: frame.minY,
                      width: visibleFrame.width, height: max(0, top - frame.minY))
    }

    /// The simulation's coordinate space: the size of `overlayFrame` in points.
    var overlaySize: SIMD2<Float> {
        SIMD2(Float(overlayFrame.width), Float(overlayFrame.height))
    }

    /// How far the visible area's bottom stands above the screen's bottom, never negative: the Dock's height when it
    /// sits at the bottom.
    var bottomInset: CGFloat {
        max(0, visibleFrame.minY - frame.minY)
    }

    /// Converts an AppKit global point into overlay coordinates: x from the left edge of `overlayFrame`,
    /// y from its top edge. Returns nil for points outside `overlayFrame`.
    func overlayPoint(fromGlobal point: CGPoint) -> SIMD2<Float>? {
        let area = overlayFrame
        guard area.contains(point) else { return nil }
        return SIMD2(Float(point.x - area.minX), Float(area.maxY - point.y))
    }

    /// The point in overlay coordinates for the scene: like `overlayPoint`, but it also follows the pointer above the
    /// overlay, up to the top of the screen, where y is negative. Nil left or right of the overlay, below the screen
    /// and above it.
    func scenePoint(fromGlobal point: CGPoint) -> SIMD2<Float>? {
        let area = overlayFrame
        let reach = CGRect(x: area.minX, y: area.minY, width: area.width, height: max(0, frame.maxY - area.minY))
        guard reach.contains(point) else { return nil }
        return SIMD2(Float(point.x - area.minX), Float(area.maxY - point.y))
    }

    init(displayID: UInt32, frame: CGRect, visibleFrame: CGRect, scale: CGFloat, safeAreaTop: CGFloat = 0) {
        self.displayID = displayID
        self.frame = frame
        self.visibleFrame = visibleFrame
        self.scale = scale
        self.safeAreaTop = safeAreaTop
    }
}

/// Reads AppKit's screens, so it stays on the main actor.
extension ScreenGeometry {
    init(screen: NSScreen) {
        self.init(displayID: Self.displayID(of: screen), frame: screen.frame,
                  visibleFrame: screen.visibleFrame, scale: screen.backingScaleFactor,
                  safeAreaTop: screen.safeAreaInsets.top)
    }

    /// The screen's display ID; 0 when AppKit gives none.
    static func displayID(of screen: NSScreen) -> UInt32 {
        let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
        return number?.uint32Value ?? 0
    }
}
