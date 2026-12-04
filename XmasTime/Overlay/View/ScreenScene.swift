import CoreGraphics
import Foundation

/// One screen's snow and scene: the simulation, the director, the ground under the snow and the flakes' look, stepped
/// by `makeFrame`. Pure, so it is tested without a Metal device; `SnowView` owns one and draws its frames. Stored in the
/// view and mutated in place, never copied per frame.
nonisolated struct ScreenScene {
    /// Whether this scene draws the tree, the snowman and the sign; the garland is always drawn.
    /// The characters stand on a hill, which comes and goes with them. Only while it is true does the scene
    /// act on the wall clock and play its shows; when it turns false, the shows end.
    var showsCharacters: Bool {
        get { director.showsCharacters }
        set {
            guard newValue != director.showsCharacters else { return }
            director.showsCharacters = newValue
            applyHill()
        }
    }
    /// What the scene shows and follows; a change reaches the scene and the snow at once. The snow keeps clear of the
    /// pointer while `avoidsPointer`, unless `reducesMotion`, and its crystals take the theme's look.
    var options: SceneOptions {
        get { director.options }
        set {
            let old = director.options
            director.options = newValue
            simulation.collectsDrift = newValue.showsDrift
            flakeLook = newValue.theme.flakes
            if old.drawsCharacters != newValue.drawsCharacters || old.corner != newValue.corner { applyHill() }
        }
    }
    var parameters: SnowParameters {
        get { simulation.parameters }
        set { simulation.parameters = newValue }
    }
    var screenCount: Int {
        get { simulation.screenCount }
        set { simulation.screenCount = newValue }
    }
    /// The scene's kept sign and tree body.
    var sceneCache: SceneCache { director.cache }
    /// How often the scene has built the sign's text.
    var signLabelBuilds: Int { director.signLabelBuilds }
    var flakeCount: Int { simulation.flakes.count }
    /// Seconds of snow simulated so far.
    var simulationTime: Double { simulation.time }

    private var geometry: ScreenGeometry
    private var simulation: SnowSimulation
    /// Plays the shows and builds the scene's shapes and labels from the wall clock, the simulation and the pointer.
    private var director: SceneDirector
    /// The chosen theme's flakes, read once per change of the options rather than every frame.
    private var flakeLook: FlakeLook
    /// The flakes of the last frame, far ones first; refilled in place every frame.
    private var flakes: [FlakeInstance] = []

    init(geometry: ScreenGeometry, seed: UInt64, parameters: SnowParameters, screenCount: Int, options: SceneOptions,
         calendar: Calendar) {
        self.geometry = geometry
        simulation = SnowSimulation(size: geometry.overlaySize, parameters: parameters,
                                    screenCount: screenCount, seed: seed)
        simulation.collectsDrift = options.showsDrift
        flakeLook = options.theme.flakes
        director = SceneDirector(seed: seed, size: simulation.size, time: simulation.time,
                                 options: options, calendar: calendar)
        applyHill()
    }

    /// Resizes the snow in place when the overlay changed size, so the flakes stay;
    /// a move alone keeps everything.
    mutating func update(geometry newGeometry: ScreenGeometry) {
        let old = geometry
        geometry = newGeometry
        if newGeometry.overlaySize != old.overlaySize {
            simulation.setSize(newGeometry.overlaySize)
            director.size = simulation.size
        }
        applyHill()
    }

    /// Starts `show` at the simulation's current time; see `SceneDirector.play(_:at:)`.
    mutating func play(_ show: SceneEvents.Show) -> Bool {
        director.play(show, at: simulation.time)
    }

    /// Settles the drift and melts the snow caps for the time the snow was off.
    mutating func settle(seconds: Float) {
        simulation.settleDrift(seconds: seconds)
        director.settle(seconds: seconds)
    }

    /// Steps the simulation and the scene by `dt` and builds the frame. `pointer` is in AppKit global coordinates.
    mutating func makeFrame(dt: Float, pointer: CGPoint, now: Date, isDark: Bool) -> SnowFrame {
        let pushesFlakes = director.options.avoidsPointer && !director.options.reducesMotion
        simulation.cursor = pushesFlakes ? geometry.overlayPoint(fromGlobal: pointer) : nil
        let scenePointer = geometry.scenePoint(fromGlobal: pointer)
        simulation.step(dt: dt)
        let time = simulation.time
        let drift = simulation.drift
        let input = SceneInput(dt: dt, time: time, drift: drift,
                               wind: Wind.speed(at: time, scale: simulation.parameters.windScale),
                               intensity: simulation.parameters.intensity, pointer: scenePointer, isDark: isDark,
                               now: now)
        director.advance(input)

        let nearStart = FlakeInstance.split(simulation.flakes, into: &flakes)
        let driftShape = DriftShape(heights: drift.surface, columnWidth: Drift.columnWidth,
                                    groundY: simulation.groundY)
        return SnowFrame(viewportPoints: simulation.size, shadowStrength: SnowFrame.shadowStrength(isDark: isDark),
                         flakes: flakes, drift: driftShape, nearFlakeStart: nearStart,
                         backShapes: director.backShapes, sceneShapes: director.sceneShapes,
                         glowShapes: director.glowShapes, glowIsAdditive: isDark, eventShapes: director.eventShapes,
                         labels: director.labels, textScale: Float(geometry.scale), sceneOpacity: director.sceneOpacity,
                         flakeLook: flakeLook)
    }

    /// Sets the ground under the snow: the hill, in the chosen corner, when this scene shows the characters and has room
    /// for them; flat otherwise. The snow already settled stays.
    private mutating func applyHill() {
        let layout = SceneLayout(size: simulation.size, corner: director.options.corner)
        guard showsCharacters, director.options.drawsCharacters, layout.fitsCharacters else {
            simulation.setDriftBase { _ in 0 }
            return
        }
        let top = Hill.top(layout: layout, dockHeight: Float(geometry.bottomInset))
        simulation.setDriftBase { x in Hill.height(at: layout.mirroredX(x), layout: layout, top: top) }
    }
}
