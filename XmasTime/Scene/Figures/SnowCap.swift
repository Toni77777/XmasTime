import CoreGraphics

nonisolated enum SnowCap {
    /// A lump of snow sitting on a horizontal edge that starts at (x, y) and is `width` long; nil when height < 0.4.
    static func lump(x: Float, y: Float, width: Float, height: Float) -> CGPath? {
        guard height >= 0.4 else { return nil }
        let x = CGFloat(x), y = CGFloat(y), w = CGFloat(width), h = CGFloat(height)
        let path = CGMutablePath()
        path.move(to: CGPoint(x: x, y: y))
        path.addCurve(to: CGPoint(x: x + 0.5 * w, y: y - 1.15 * h),
                      control1: CGPoint(x: x - 0.6 * h, y: y - 1.1 * h),
                      control2: CGPoint(x: x + 0.3 * w, y: y - 1.6 * h))
        path.addCurve(to: CGPoint(x: x + w, y: y),
                      control1: CGPoint(x: x + 0.72 * w, y: y - 1.7 * h),
                      control2: CGPoint(x: x + w + 0.6 * h, y: y - h))
        path.closeSubpath()
        return path
    }
}
