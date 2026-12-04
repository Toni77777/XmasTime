import Metal

/// Label textures are made per content and per scale.
private nonisolated struct TextTextureKey: Hashable {
    var content: TextContent
    var scale: Float
}

private struct TextTexture {
    /// Nil when the content has nothing to draw or the texture could not be made.
    var texture: MTLTexture?
    /// The last frame whose labels used it.
    var frame: Int
}

/// The textures of the labels on screen: one per content and scale, made when a label is first drawn
/// and dropped when a frame no longer uses it.
struct LabelTextures {
    /// How many textures have been made.
    private(set) var builds = 0
    /// The texture of each label given to the last `prepare`, in the labels' order; nil where there is nothing to draw.
    private(set) var current: [MTLTexture?] = []
    /// The textures of the labels' contents in use, each with the number of the last frame that used it.
    private var textures: [TextTextureKey: TextTexture] = [:]
    /// Counts prepared frames, to tell which textures the current frame's labels use.
    private var frameNumber = 0

    /// Finds or makes the texture of each label and drops the textures none of them uses.
    mutating func prepare(for labels: [TextLabel], scale: Float, device: MTLDevice) {
        frameNumber &+= 1
        current.removeAll(keepingCapacity: true)
        var used = 0
        for label in labels {
            let key = TextTextureKey(content: label.content, scale: scale)
            if let index = textures.index(forKey: key) {
                if textures.values[index].frame != frameNumber {
                    textures.values[index].frame = frameNumber
                    used += 1
                }
                current.append(textures.values[index].texture)
            } else {
                let texture = makeTexture(for: label.content, scale: scale, device: device)
                textures[key] = TextTexture(texture: texture, frame: frameNumber)
                used += 1
                current.append(texture)
            }
        }
        if textures.count > used {
            textures = textures.filter { $0.value.frame == frameNumber }
        }
    }

    /// The content rasterised at `scale`, or nil when it has nothing to draw or the texture cannot be made.
    private mutating func makeTexture(for content: TextContent, scale: Float, device: MTLDevice) -> MTLTexture? {
        let bitmap = TextRaster.bitmap(for: content, scale: scale)
        guard bitmap.width > 0, bitmap.height > 0 else { return nil }
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm, width: bitmap.width, height: bitmap.height, mipmapped: false)
        descriptor.usage = .shaderRead
        descriptor.storageMode = .shared
        guard let texture = device.makeTexture(descriptor: descriptor) else { return nil }
        texture.replace(region: MTLRegionMake2D(0, 0, bitmap.width, bitmap.height), mipmapLevel: 0,
                        withBytes: bitmap.bytes, bytesPerRow: bitmap.width * 4)
        builds += 1
        return texture
    }
}
