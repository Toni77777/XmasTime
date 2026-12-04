import Metal

/// Per-frame values for both shader stages. Same layout as `FrameUniforms` in Shaders.metal.
private struct FrameUniforms {
    var viewportPoints: SIMD2<Float>
    var shadowStrength: Float
    /// Scales the shapes' premultiplied colours: the scene's opacity for the scene shapes, 1 for every other draw. It fills
    /// the four bytes before `flake`, which starts at offset 16 as in the shader.
    var opacity: Float = 1
    /// The flake look: rgb the body colour, w 0 for branched crystals and 1 for plates.
    var flake: SIMD4<Float>

    /// The frame's values, at full opacity.
    init(_ frame: SnowFrame) {
        viewportPoints = frame.viewportPoints
        shadowStrength = frame.shadowStrength
        flake = SIMD4(frame.flakeLook.color, frame.flakeLook.shape == .plate ? 1 : 0)
    }
}

/// Draws one frame in a single render pass: far flakes, the back shapes, the drift mesh, the scene shapes,
/// the labels, the near flakes, the event shapes and the glow. Flakes are antialiased premultiplied dots and crystals
/// in the frame's flake look, with a thin cool shadow, drawn with instanced draws.
final class SnowRenderer {
    static let pixelFormat: MTLPixelFormat = .bgra8Unorm
    /// Matches the default maximum drawable count of `CAMetalLayer`, so at most this many frames are in flight.
    static let maxFramesInFlight = 3

    let pipelines: RenderPipelines
    var device: MTLDevice { pipelines.device }
    /// How many label textures have been made.
    var textTextureBuilds: Int { labelTextures.builds }
    private var instanceBuffers = BufferRing()
    private var driftBuffers = BufferRing()
    private var shapeBuffers = BufferRing()
    private var nextBufferIndex = 0
    private var labelTextures = LabelTextures()
    /// The six vertices of one label, refilled for each.
    private var labelQuad: [TextVertex] = []
    /// Cleared and refilled every frame, so no mesh is allocated per frame and a stale one is never drawn.
    private var driftVertices: [DriftVertex] = []

    /// Owns only its per-frame buffers.
    init(pipelines: RenderPipelines) {
        self.pipelines = pipelines
    }

    /// Builds its own pipelines. Returns nil when the device is nil or a pipeline cannot be built.
    convenience init?(device: MTLDevice?) {
        guard let pipelines = RenderPipelines(device: device) else { return nil }
        self.init(pipelines: pipelines)
    }

    /// Refills `driftVertices` for this frame, leaving it empty when there is no drift.
    private func fillDriftVertices(for frame: SnowFrame) {
        driftVertices.removeAll(keepingCapacity: true)
        guard let drift = frame.drift else { return }
        DriftMesh.append(drift, viewportHeight: frame.viewportPoints.y, shadowStrength: frame.shadowStrength,
                         into: &driftVertices)
    }

    /// Encodes one render pass that clears or loads the target as `pass` says, then draws the frame over it.
    /// An empty frame still runs the pass, so the target is cleared.
    func encode(_ frame: SnowFrame, pass: MTLRenderPassDescriptor, commandBuffer: MTLCommandBuffer) {
        guard let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: pass) else { return }
        defer { encoder.endEncoding() }
        labelTextures.prepare(for: frame.labels, scale: frame.textScale, device: device)
        let flakes = frame.flakes
        fillDriftVertices(for: frame)
        let shapeCount = frame.backShapes.count + frame.sceneShapes.count + frame.glowShapes.count
            + frame.eventShapes.count
        guard !flakes.isEmpty || !driftVertices.isEmpty || shapeCount > 0 || !frame.labels.isEmpty else { return }

        let slot = nextBufferIndex
        nextBufferIndex = (slot + 1) % Self.maxFramesInFlight
        var uniforms = FrameUniforms(frame)
        let uniformsLength = MemoryLayout<FrameUniforms>.stride
        let flakeBuffer = instanceBuffers.fill(slot: slot, with: flakes, device: device)
        let shapeBuffer = shapeBuffers.fill(slot: slot, with: frame.backShapes, frame.sceneShapes, frame.glowShapes,
                                            frame.eventShapes, device: device)

        func drawFlakes(_ range: Range<Int>) {
            guard !range.isEmpty, let flakeBuffer else { return }
            encoder.setRenderPipelineState(pipelines.flake)
            encoder.setVertexBuffer(flakeBuffer, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: uniformsLength, index: 1)
            encoder.setFragmentBytes(&uniforms, length: uniformsLength, index: 0)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4,
                                   instanceCount: range.count, baseInstance: range.lowerBound)
        }
        func drawShapes(_ range: Range<Int>, pipeline: MTLRenderPipelineState) {
            guard !range.isEmpty, let shapeBuffer else { return }
            encoder.setRenderPipelineState(pipeline)
            encoder.setVertexBuffer(shapeBuffer, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: uniformsLength, index: 1)
            encoder.drawPrimitives(type: .triangle, vertexStart: range.lowerBound, vertexCount: range.count)
        }
        func drawLabels() {
            guard !frame.labels.isEmpty else { return }
            encoder.setRenderPipelineState(pipelines.text)
            encoder.setVertexBytes(&uniforms, length: uniformsLength, index: 1)
            encoder.setFragmentSamplerState(pipelines.textSampler, index: 0)
            for index in frame.labels.indices {
                guard let texture = labelTextures.current[index] else { continue }
                TextVertex.setQuad(&labelQuad, for: frame.labels[index])
                encoder.setVertexBytes(labelQuad, length: labelQuad.count * MemoryLayout<TextVertex>.stride, index: 0)
                encoder.setFragmentTexture(texture, index: 0)
                encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: labelQuad.count)
            }
        }

        let nearStart = min(max(frame.nearFlakeStart, 0), flakes.count)
        let sceneStart = frame.backShapes.count, glowStart = sceneStart + frame.sceneShapes.count
        let eventStart = glowStart + frame.glowShapes.count

        drawFlakes(0..<nearStart)
        drawShapes(0..<sceneStart, pipeline: pipelines.shape)
        if !driftVertices.isEmpty, let buffer = driftBuffers.fill(slot: slot, with: driftVertices, device: device) {
            encoder.setRenderPipelineState(pipelines.drift)
            encoder.setVertexBuffer(buffer, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: uniformsLength, index: 1)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: driftVertices.count)
        }
        uniforms.opacity = frame.sceneOpacity
        drawShapes(sceneStart..<glowStart, pipeline: pipelines.shape)
        uniforms.opacity = 1
        drawLabels()
        drawFlakes(nearStart..<flakes.count)
        drawShapes(eventStart..<shapeCount, pipeline: pipelines.shape)
        drawShapes(glowStart..<eventStart,
                   pipeline: frame.glowIsAdditive ? pipelines.additiveShape : pipelines.shape)
    }
}
