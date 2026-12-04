import MetalKit
import QuartzCore

/// Steps the snow simulation and the winter scene and draws them once per display frame.
final class SnowView: MTKView, MTKViewDelegate {
    /// Whether this view draws the tree, the snowman and the sign; the garland is always drawn.
    /// The characters stand on a hill, which comes and goes with them. Only while it is true does the scene
    /// act on the wall clock and play its shows; when it turns false, the shows end.
    var showsCharacters: Bool {
        get { scene.showsCharacters }
        set { scene.showsCharacters = newValue }
    }
    /// What the scene shows and follows; a change reaches the scene and the snow at once. The snow keeps clear of the
    /// pointer while `avoidsPointer`, unless `reducesMotion`, and its crystals take the theme's look.
    var options: SceneOptions {
        get { scene.options }
        set { scene.options = newValue }
    }
    /// The scene's kept sign and tree body.
    var sceneCache: SceneCache { scene.sceneCache }
    /// How often the scene has built the sign's text.
    var signLabelBuilds: Int { scene.signLabelBuilds }

    let seed: UInt64
    let renderer: SnowRenderer
    private let commandQueue: MTLCommandQueue?
    private let pointer: () -> CGPoint
    private let wallClock: () -> Date
    /// The snow and the scene this view draws. Changed in place every frame, never copied.
    private var scene: ScreenScene
    private var frameClock = FrameClock()
    /// True only inside `presentNow`, whose frame `draw(in:)` presents itself.
    private var presentsImmediately = false
    /// Frames `presentNow` presented.
    private(set) var immediateFrames = 0
    /// The window's alpha when the last of them was presented.
    private(set) var immediateFrameAlpha: CGFloat?

    init(geometry: ScreenGeometry, renderer: SnowRenderer, seed: UInt64,
         parameters: SnowParameters, screenCount: Int,
         pointer: @escaping () -> CGPoint = { NSEvent.mouseLocation },
         options: SceneOptions = SceneOptions(), calendar: Calendar = .autoupdatingCurrent,
         wallClock: @escaping () -> Date = { Date() }, frameRate: Int = FrameRate.standard) {
        self.renderer = renderer
        commandQueue = renderer.device.makeCommandQueue()
        self.seed = seed
        self.pointer = pointer
        self.wallClock = wallClock
        scene = ScreenScene(geometry: geometry, seed: seed, parameters: parameters, screenCount: screenCount,
                            options: options, calendar: calendar)
        super.init(frame: CGRect(origin: .zero, size: geometry.overlayFrame.size), device: renderer.device)
        colorPixelFormat = SnowRenderer.pixelFormat
        clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        layer?.isOpaque = false
        // The renderer's instance buffers assume exactly this many frames in flight.
        (layer as? CAMetalLayer)?.maximumDrawableCount = SnowRenderer.maxFramesInFlight
        preferredFramesPerSecond = frameRate
        framebufferOnly = true
        delegate = self
        isRunning = false
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    var parameters: SnowParameters {
        get { scene.parameters }
        set { scene.parameters = newValue }
    }

    var screenCount: Int {
        get { scene.screenCount }
        set { scene.screenCount = newValue }
    }

    /// False pauses the display loop and the frame clock, so the snow resumes without a jump.
    var isRunning: Bool {
        get { !isPaused }
        set {
            isPaused = !newValue
            if newValue { frameClock.resume() } else { frameClock.pause() }
        }
    }

    var flakeCount: Int { scene.flakeCount }

    /// Seconds of snow simulated so far; it stands still while the view is paused.
    var simulationTime: Double { scene.simulationTime }

    /// Follows the current appearance, so a switch between light and dark needs no notification.
    var shadowStrength: Float {
        SnowFrame.shadowStrength(isDark: isDark)
    }

    private var isDark: Bool {
        effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
    }

    /// Resizes the snow in place when the overlay changed size, so the flakes stay;
    /// a move alone keeps everything.
    func update(geometry newGeometry: ScreenGeometry) {
        scene.update(geometry: newGeometry)
    }

    /// Starts `show` at the simulation's current time, unless the same kind of show is still running. Taken only
    /// while the view runs and shows the characters, so nothing waits on a paused view to start late; the bubble,
    /// the ornament pop and the star flare also need room for the characters. True when the show was taken.
    @discardableResult
    func play(_ show: SceneEvents.Show) -> Bool {
        guard isRunning else { return false }
        return scene.play(show)
    }

    /// Settles the drift and melts the snow caps for the time the snow was off.
    func settleScene(seconds: Float) {
        scene.settle(seconds: seconds)
    }

    /// Steps the simulation and the scene by `dt`, then builds the frame to draw.
    func makeFrame(dt: Float) -> SnowFrame {
        scene.makeFrame(dt: dt, pointer: pointer(), now: wallClock(), isDark: isDark)
    }

    /// Draws one frame with a zero step and presents it inside the current Core Animation transaction before
    /// returning; meant for a paused view whose window is still transparent.
    func presentNow() {
        presentsWithTransaction = true
        presentsImmediately = true
        draw()                                      // paused, so the frame clock steps by zero
        presentsImmediately = false
        CATransaction.flush()
        presentsWithTransaction = false
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        let frame = makeFrame(dt: frameClock.tick(now: CACurrentMediaTime()))
        guard let pass = currentRenderPassDescriptor, let drawable = currentDrawable,
              let commandBuffer = commandQueue?.makeCommandBuffer() else { return }
        renderer.encode(frame, pass: pass, commandBuffer: commandBuffer)
        if presentsImmediately {
            // Presented with the transaction: by hand, once the frame's work is scheduled.
            commandBuffer.commit()
            commandBuffer.waitUntilScheduled()
            drawable.present()
            immediateFrames += 1
            immediateFrameAlpha = window?.alphaValue
        } else {
            commandBuffer.present(drawable)
            commandBuffer.commit()
        }
    }
}
