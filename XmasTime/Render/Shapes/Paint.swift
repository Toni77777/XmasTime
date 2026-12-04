import simd

nonisolated extension SIMD4 where Scalar == Float {
    /// A straight (not premultiplied) colour from `0xRRGGBB`.
    static func rgb(_ hex: UInt32, alpha: Float = 1) -> SIMD4<Float> {
        SIMD4<Float>(Float((hex >> 16) & 0xFF) / 255, Float((hex >> 8) & 0xFF) / 255, Float(hex & 0xFF) / 255, alpha)
    }
}

/// How a shape is coloured. Colours are straight RGBA; positions are points, origin top-left.
nonisolated enum Paint: Equatable {
    case solid(SIMD4<Float>)
    case linear(from: SIMD2<Float>, to: SIMD2<Float>, start: SIMD4<Float>, end: SIMD4<Float>)
    case radial(center: SIMD2<Float>, radius: Float, inner: SIMD4<Float>, outer: SIMD4<Float>)
}
