import Foundation
import simd

/// What one frame gives the scene.
nonisolated struct SceneInput {
    var dt: Float
    /// The simulation's time, which stops while the view is paused.
    var time: Double
    var drift: Drift
    var wind: Float
    var intensity: Float
    /// The pointer in overlay coordinates, also above the overlay; nil when it is elsewhere.
    var pointer: SIMD2<Float>?
    var isDark: Bool
    /// The wall clock.
    var now: Date
}

/// Runs the scene of one screen: follows the wall clock, plays the shows, steps the scene's state and builds
/// the shapes and labels of each frame. The garland is always built; the characters only while
/// `showsCharacters` and the overlay has room for them.
nonisolated struct SceneDirector {
    /// The figures' opacity while the pointer is over them.
    static let fadedOpacity: Float = 0.35
    /// How fast the figures' opacity eases toward its target, per second: most of the way in about a quarter second.
    private static let fadeRate: Float = 12

    /// Turning it off ends every show and forgets the wall clock, the countdown and the kept labels.
    var showsCharacters = false {
        didSet { if oldValue, !showsCharacters { forgetTheShows() } }
    }
    /// Turning `reducesMotion` on ends a running sleigh, fireworks or star flare. Another theme shows from the next frame,
    /// and the shows go on.
    var options: SceneOptions {
        didSet {
            if options.reducesMotion, !oldValue.reducesMotion { events.endMovingShows() }
            guard options.holiday != oldValue.holiday else { return }
            clock.holiday = options.holiday
            sceneLabels.dropSign()
        }
    }
    /// The overlay's size, points.
    var size: SIMD2<Float> {
        didSet { events.size = size }
    }
    // Separate properties, so two of them can be passed `inout` to one call; refilled every frame.
    private(set) var backShapes: [ShapeVertex] = []
    private(set) var sceneShapes: [ShapeVertex] = []
    private(set) var glowShapes: [ShapeVertex] = []
    private(set) var eventShapes: [ShapeVertex] = []
    private(set) var labels: [TextLabel] = []
    /// The opacity of the scene shapes and of the sign's and the bubble's text: 1, or easing toward `fadedOpacity`
    /// while `options.fadesUnderPointer` and the pointer is over the figures.
    private(set) var sceneOpacity: Float = 1
    /// The sign and the tree's body, kept between frames until the snow under or on them has visibly grown.
    private(set) var cache = SceneCache()
    /// The chosen theme's figures built for the overlay's unit; built again before a frame whose theme or unit is another.
    private(set) var meshes: ThemeMeshes
    /// How often the sign's text has been built.
    var signLabelBuilds: Int { sceneLabels.signBuilds }

    private let seed: UInt64
    private var scene: SceneState
    /// The sign's and the bubble's text, kept between frames.
    private var sceneLabels = SceneLabels()
    /// Follows the wall clock for the scene: the countdown and the scheduled moments.
    private var clock: CountdownClock
    /// The shows playing now. They run on the simulation's time, which stops while the view is paused,
    /// so a resumed view never makes a show jump.
    private var events: SceneEvents

    init(seed: UInt64, size: SIMD2<Float>, time: Double, options: SceneOptions = SceneOptions(), calendar: Calendar) {
        self.seed = seed
        self.options = options
        self.size = size
        scene = SceneState(seed: seed, time: time)
        clock = CountdownClock(holiday: options.holiday, calendar: calendar)
        events = SceneEvents(seed: seed, size: size)
        meshes = ThemeMeshes(theme: options.theme, unit: SceneLayout(size: size).unit)
    }

    /// Starts `show` at `time` unless the same kind is still running. Taken only while the characters are shown;
    /// the bubble, the ornament pop and the star flare also need room for them. The sleigh, the fireworks and the star
    /// flare are refused while `options.reducesMotion`. True when taken.
    @discardableResult
    mutating func play(_ show: SceneEvents.Show, at time: Double) -> Bool {
        guard showsCharacters else { return false }
        switch show {
        case .bubble, .ornamentPop:
            guard options.drawsCharacters, SceneLayout(size: size).fitsCharacters else { return false }
        case .starFlare:
            guard !options.reducesMotion, options.drawsCharacters, SceneLayout(size: size).fitsCharacters else { return false }
        case .fireworks, .sleigh:
            guard !options.reducesMotion else { return false }
        }
        events.play(show, at: time)
        return true
    }

    /// Melts the snow caps for the time the snow was off.
    mutating func settle(seconds: Float) {
        scene.settle(seconds: seconds)
    }

    /// Steps the scene to `input.time` and rebuilds the five lists.
    mutating func advance(_ input: SceneInput) {
        let time = input.time
        let drift = input.drift
        let layout = SceneLayout(size: size, corner: options.corner)
        if meshes.theme != options.theme || meshes.unit != layout.unit {
            meshes = ThemeMeshes(theme: options.theme, unit: layout.unit)
        }
        let wind = input.wind
        let isDark = input.isDark
        if showsCharacters {
            play(clock.read(input.now), at: time)
            events.step(to: time)
        }
        let withCharacters = showsCharacters && options.drawsCharacters && layout.fitsCharacters
        let head = withCharacters ? Snowman.body(layout: layout, drift: drift).head : nil
        // The figures are placed for the right corner, so they see the pointer where it is in that placement.
        let figurePointer = layout.mirrored(input.pointer)
        // Under Reduce Motion the pointer lifts no span and the snowman does not look at it; the figures still fade under it.
        let movingPointer = options.reducesMotion ? nil : input.pointer
        let lookTarget = head.flatMap { SceneState.lookTarget(cursor: layout.mirrored(movingPointer), head: $0, unit: layout.unit) }
        fade(under: figurePointer, layout: layout, drift: drift, dt: input.dt, withCharacters: withCharacters)
        scene.advance(dt: input.dt, time: time, intensity: input.intensity,
                      liftTargets: options.showsGarland ? Garland.liftTargets(layout: layout, cursor: movingPointer) : [],
                      lookTarget: lookTarget)
        // While the tree is drawn, the star's flare brightens every bulb, the garland's too.
        let flareAge = withCharacters ? events.flareAge(at: time) : nil
        var lit = options.lights
        if let flareAge { lit.boost = StarFlare.envelope(age: flareAge) }

        backShapes.removeAll(keepingCapacity: true)
        sceneShapes.removeAll(keepingCapacity: true)
        glowShapes.removeAll(keepingCapacity: true)
        eventShapes.removeAll(keepingCapacity: true)
        labels.removeAll(keepingCapacity: true)
        if options.showsGarland {
            Garland.append(layout: layout, time: time, wind: wind, lifts: scene.lifts, lights: lit,
                           look: meshes.garlandLook(isDark: isDark), still: options.reducesMotion,
                           wire: &backShapes, glow: &glowShapes)
        }
        if let head, let countdown = clock.countdown {
            appendCharacters(layout: layout, drift: drift, time: time, wind: wind, head: head, countdown: countdown,
                             lights: lit, flareAge: flareAge)
        }
        if showsCharacters {
            events.sleigh?.append(layout: layout, time: time, isDark: isDark, silhouette: &eventShapes, sparks: &glowShapes)
            events.fireworks?.append(unit: layout.unit, isDark: isDark, into: &glowShapes)
        }
    }

    /// Starts what the schedule brought, less what the options switched off; under Reduce Motion the sleigh, the
    /// fireworks and the star flare are skipped, not kept for later.
    private mutating func play(_ reading: CountdownClock.Reading, at time: Double) {
        if reading.addsOrnament, options.drawsCharacters { events.play(.ornamentPop, at: time) }
        guard !options.reducesMotion else { return }
        for event in reading.events {
            switch event {
            case .newDay: break
            case .fireworks: events.play(.fireworks(duration: SceneEvents.midnightFireworks, newYear: true), at: time)
            case .starFlare: if options.drawsCharacters { events.play(.starFlare, at: time) }
            case .sleigh: if options.hourlySleigh { events.play(.sleigh, at: time) }
            }
        }
    }

    /// Eases `sceneOpacity` toward `fadedOpacity` while `pointer`, in right-corner coordinates, is over the figures and
    /// toward 1 elsewhere. Without the fade asked for or the characters drawn it is 1 at once and nothing is measured.
    private mutating func fade(under pointer: SIMD2<Float>?, layout: SceneLayout, drift: Drift, dt: Float, withCharacters: Bool) {
        guard options.fadesUnderPointer, withCharacters else {
            sceneOpacity = 1
            return
        }
        let target = Self.figuresCover(pointer, layout: layout, drift: drift) ? Self.fadedOpacity : 1
        sceneOpacity += (target - sceneOpacity) * min(1, dt * Self.fadeRate)
    }

    /// Whether `point`, in right-corner coordinates, lies in the box from the sign's left edge to the snowman's right
    /// edge and from just above the star down to the bottom of the overlay.
    private static func figuresCover(_ point: SIMD2<Float>?, layout: SceneLayout, drift: Drift) -> Bool {
        guard let point else { return false }
        let u = layout.unit
        let top = Tree.starCenter(base: Tree.base(layout: layout, drift: drift), unit: u).y - 16 * u
        return point.x >= layout.figuresLeft && point.x <= layout.figuresRight
            && point.y >= top && point.y <= layout.size.y
    }

    /// Ends every show and forgets the last wall-clock reading, the countdown and the labels,
    /// so the scene starts afresh when it shows the characters again.
    private mutating func forgetTheShows() {
        events = SceneEvents(seed: seed, size: size)
        clock.reset()
        sceneLabels.reset()
    }

    /// The sign, the tree with its ornaments, gifts and lights, the snowman with his bubble, and the labels on them.
    /// Built for the right corner; for the left corner what this frame adds is mirrored at the end, while the cache
    /// hands over its part already mirrored.
    private mutating func appendCharacters(layout: SceneLayout, drift: Drift, time: Double, wind: Float, head: SIMD2<Float>,
                                           countdown: Countdown, lights: LightSettings, flareAge: Double?) {
        let u = layout.unit
        // The newest ornament is drawn on its own while it pops.
        let popAge = countdown.ornaments > 0 ? events.popAge(at: time) : nil
        guard let treeBase = cache.appendStatic(layout: layout, drift: drift, capAmount: scene.capAmount,
                                                ornaments: popAge == nil ? countdown.ornaments : countdown.ornaments - 1,
                                                gifts: countdown.gifts, showsSign: options.showsSign, meshes: meshes,
                                                into: &sceneShapes)
        else { return }
        let movingStart = sceneShapes.count
        let glowStart = glowShapes.count
        let labelStart = labels.count
        if let popAge {
            Ornaments.appendOne(countdown.ornaments - 1, base: treeBase, unit: u, scale: Ornaments.popScale(age: popAge),
                                meshes: meshes, into: &sceneShapes)
        }
        Tree.appendLights(layout: layout, base: treeBase, time: time, lights: lights,
                          haloScale: countdown.starIsBright ? 1.5 : 1, meshes: meshes, body: &sceneShapes, glow: &glowShapes)
        if let flareAge {
            StarFlare.append(center: Tree.starCenter(base: treeBase, unit: u), unit: u, age: flareAge, into: &glowShapes)
        }
        Snowman.append(layout: layout, drift: drift, pose: Snowman.pose(state: scene, time: time, wind: wind),
                       time: time, capAmount: scene.capAmount, meshes: meshes, into: &sceneShapes)
        let bubbleOpacity = events.bubbleAge(at: time).map { Bubble.opacity(age: $0) } ?? 0
        if bubbleOpacity > 0 {
            Bubble.append(layout: layout, head: head, opacity: bubbleOpacity, into: &sceneShapes)
        }
        // The sign's text sits where the cache built the board; the New Year greeting shows while the New Year's
        // midnight fireworks run, never for fireworks started by hand.
        // Both texts fade with the figures.
        if options.showsSign,
           var label = sceneLabels.sign(phase: countdown.phase, holiday: clock.holiday, greeting: events.showsNewYearGreeting,
                                        boardCenter: cache.signBoardCenter, boardBuild: cache.rebuilds, layout: layout,
                                        look: meshes.signLook) {
            label.opacity *= sceneOpacity
            labels.append(label)
        }
        if bubbleOpacity > 0 {
            var label = sceneLabels.bubble(layout: layout, head: head, opacity: bubbleOpacity)
            label.opacity *= sceneOpacity
            labels.append(label)
        } else {
            sceneLabels.dropBubble()
        }
        if layout.corner == .left {
            let width = layout.size.x
            ShapeVertex.mirror(&sceneShapes, from: movingStart, width: width)
            ShapeVertex.mirror(&glowShapes, from: glowStart, width: width)
            for i in labelStart..<labels.count {
                labels[i] = labels[i].mirrored(width: width)
            }
        }
    }
}
