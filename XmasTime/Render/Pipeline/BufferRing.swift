import Metal

/// One shared buffer per frame in flight, each growing on its own, so a frame never overwrites
/// data the GPU still reads.
struct BufferRing {
    private var buffers = [MTLBuffer?](repeating: nil, count: SnowRenderer.maxFramesInFlight)
    private var capacities = [Int](repeating: 0, count: SnowRenderer.maxFramesInFlight)

    /// Copies `parts` one after another into the buffer of `slot`, growing it when they do not fit.
    /// Nil when there is nothing to copy.
    mutating func fill<Element>(slot: Int, with parts: [Element]..., device: MTLDevice) -> MTLBuffer? {
        let count = parts.reduce(0) { $0 + $1.count }
        guard count > 0 else { return nil }
        if count > capacities[slot] {
            let capacity = max(count, capacities[slot] * 2)
            buffers[slot] = device.makeBuffer(length: capacity * MemoryLayout<Element>.stride,
                                              options: .storageModeShared)
            capacities[slot] = buffers[slot] == nil ? 0 : capacity
        }
        guard let buffer = buffers[slot] else { return nil }
        var offset = 0
        for part in parts {
            part.withUnsafeBytes { bytes in
                guard let base = bytes.baseAddress, bytes.count > 0 else { return }
                (buffer.contents() + offset).copyMemory(from: base, byteCount: bytes.count)
                offset += bytes.count
            }
        }
        return buffer
    }
}
