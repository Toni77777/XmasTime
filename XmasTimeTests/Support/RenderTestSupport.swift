import Metal
import Testing
@testable import XmasTime

/// One pixel of a `bgra8Unorm` texture, in memory order.
struct BGRA: Equatable {
    var b: UInt8, g: UInt8, r: UInt8, a: UInt8
}

struct RenderTestError: Error {}

/// A frame that has been encoded and committed but may still be running on the GPU.
struct CommittedFrame {
    let texture: MTLTexture
    let commandBuffer: MTLCommandBuffer

    /// Waits for the GPU and returns the pixels as rows, counted from the top left.
    func pixels() -> [[BGRA]] {
        commandBuffer.waitUntilCompleted()
        return readPixels(of: texture)
    }
}

let transparent = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)

/// Encodes the frame into a new square texture of `side` pixels cleared to `clear`
/// and commits the command buffer without waiting for it.
func commitFrame(_ renderer: SnowRenderer, queue: MTLCommandQueue, frame: SnowFrame, side: Int,
                 clear: MTLClearColor = transparent) throws -> CommittedFrame {
    let descriptor = MTLTextureDescriptor.texture2DDescriptor(
        pixelFormat: SnowRenderer.pixelFormat, width: side, height: side, mipmapped: false)
    descriptor.usage = [.renderTarget, .shaderRead]
    descriptor.storageMode = .shared
    guard let texture = renderer.device.makeTexture(descriptor: descriptor),
          let commandBuffer = queue.makeCommandBuffer() else { throw RenderTestError() }

    let pass = MTLRenderPassDescriptor()
    pass.colorAttachments[0].texture = texture
    pass.colorAttachments[0].loadAction = .clear
    pass.colorAttachments[0].storeAction = .store
    pass.colorAttachments[0].clearColor = clear

    renderer.encode(frame, pass: pass, commandBuffer: commandBuffer)
    commandBuffer.commit()
    return CommittedFrame(texture: texture, commandBuffer: commandBuffer)
}

func makeQueue(_ renderer: SnowRenderer) throws -> MTLCommandQueue {
    guard let queue = renderer.device.makeCommandQueue() else { throw RenderTestError() }
    return queue
}

/// Renders the frame, waits for the GPU and returns the pixels as rows, counted from the top left.
func render(_ renderer: SnowRenderer, frame: SnowFrame, side: Int,
            clear: MTLClearColor = transparent) throws -> [[BGRA]] {
    try commitFrame(renderer, queue: makeQueue(renderer), frame: frame, side: side, clear: clear).pixels()
}

func renderer() throws -> SnowRenderer {
    try #require(SnowRenderer(device: MTLCreateSystemDefaultDevice()))
}

func readPixels(of texture: MTLTexture) -> [[BGRA]] {
    let side = texture.width
    let bytesPerRow = side * 4
    var bytes = [UInt8](repeating: 0, count: bytesPerRow * side)
    bytes.withUnsafeMutableBytes { buffer in
        texture.getBytes(buffer.baseAddress!, bytesPerRow: bytesPerRow,
                         from: MTLRegionMake2D(0, 0, side, side), mipmapLevel: 0)
    }
    return (0..<side).map { y in
        (0..<side).map { x in
            let i = y * bytesPerRow + x * 4
            return BGRA(b: bytes[i], g: bytes[i + 1], r: bytes[i + 2], a: bytes[i + 3])
        }
    }
}
