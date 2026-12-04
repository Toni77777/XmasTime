import Metal

/// Every pipeline state the renderer uses, built once per device and shared by all renderers.
final class RenderPipelines {
    let device: MTLDevice
    let flake: MTLRenderPipelineState
    let drift: MTLRenderPipelineState
    /// Filled shapes with premultiplied blending.
    let shape: MTLRenderPipelineState
    /// Filled shapes added to what is below them.
    let additiveShape: MTLRenderPipelineState
    /// Textured label quads with premultiplied blending.
    let text: MTLRenderPipelineState
    /// Samples label textures linearly, clamped to their edges.
    let textSampler: MTLSamplerState

    /// Returns nil when the device is nil or a pipeline or the sampler cannot be built.
    init?(device: MTLDevice?) {
        guard let device,
              let library = try? device.makeDefaultLibrary(bundle: .main),
              let flake = Self.makePipeline(device: device, library: library,
                                            vertex: "flakeVertex", fragment: "flakeFragment"),
              let drift = Self.makePipeline(device: device, library: library,
                                            vertex: "driftVertex", fragment: "driftFragment"),
              let shape = Self.makePipeline(device: device, library: library,
                                            vertex: "shapeVertex", fragment: "shapeFragment"),
              let additiveShape = Self.makePipeline(device: device, library: library,
                                                    vertex: "shapeVertex", fragment: "shapeFragment",
                                                    additive: true),
              let text = Self.makePipeline(device: device, library: library,
                                           vertex: "textVertex", fragment: "textFragment"),
              let textSampler = Self.makeTextSampler(device: device)
        else { return nil }
        self.device = device
        self.flake = flake
        self.drift = drift
        self.shape = shape
        self.additiveShape = additiveShape
        self.text = text
        self.textSampler = textSampler
    }

    private static func makeTextSampler(device: MTLDevice) -> MTLSamplerState? {
        let descriptor = MTLSamplerDescriptor()
        descriptor.minFilter = .linear
        descriptor.magFilter = .linear
        descriptor.sAddressMode = .clampToEdge
        descriptor.tAddressMode = .clampToEdge
        return device.makeSamplerState(descriptor: descriptor)
    }

    /// A pipeline with premultiplied alpha blending, or with additive blending when `additive`.
    private static func makePipeline(device: MTLDevice, library: MTLLibrary, vertex: String, fragment: String,
                                     additive: Bool = false) -> MTLRenderPipelineState? {
        guard let vertexFunction = library.makeFunction(name: vertex),
              let fragmentFunction = library.makeFunction(name: fragment) else { return nil }
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertexFunction
        descriptor.fragmentFunction = fragmentFunction
        let color = descriptor.colorAttachments[0]!
        color.pixelFormat = SnowRenderer.pixelFormat
        color.isBlendingEnabled = true
        color.rgbBlendOperation = .add
        color.alphaBlendOperation = .add
        color.sourceRGBBlendFactor = .one
        color.sourceAlphaBlendFactor = .one
        color.destinationRGBBlendFactor = additive ? .one : .oneMinusSourceAlpha
        color.destinationAlphaBlendFactor = additive ? .one : .oneMinusSourceAlpha
        return try? device.makeRenderPipelineState(descriptor: descriptor)
    }
}
