import CoreGraphics
import Foundation
import simd
import Testing
@testable import XmasTime

/// This function is not on the main actor and calls the pure code synchronously, so it compiles only while the
/// simulation, the scene and the mesh builders stay `nonisolated`. On the main actor every closure in that code
/// is checked on each call, which once tripled the app's load.
@Test nonisolated func pureCodeIsNotTiedToTheMainActor() {
    let size = SIMD2<Float>(1512, 945)
    let layout = SceneLayout(size: size), lights = LightSettings()
    var simulation = SnowSimulation(size: size, parameters: .moderate, screenCount: 1, seed: 1)
    simulation.step(dt: 1.0 / 60)
    let drift = simulation.drift
    var state = SceneState(seed: 1)
    state.advance(dt: 1.0 / 60, time: 1, intensity: 0.37, liftTargets: Garland.liftTargets(layout: layout, cursor: nil), lookTarget: nil)
    let meshes = ThemeMeshes(theme: .classic, unit: layout.unit)
    let garland = Garland.shapes(layout: layout, time: 1, wind: 5, lifts: state.lifts, lights: lights, look: meshes.garlandLook(isDark: false))
    let tree = Tree.shapes(layout: layout, drift: drift, time: 1, lights: lights, capAmount: 0.5, meshes: meshes)
    let snowman = Snowman.shapes(layout: layout, drift: drift, pose: Snowman.pose(state: state, time: 1, wind: 5), time: 1, capAmount: 0.5, meshes: meshes)
    let sign = Sign.shapes(layout: layout, drift: drift, capAmount: 0.5, meshes: meshes)
    let square = ShapeMesh.fill([SIMD2<Float>(0, 0), SIMD2(10, 0), SIMD2(10, 10), SIMD2(0, 10)], paint: .solid(.rgb(0xFFFFFF)))
    let driftVertices = DriftMesh.vertices(for: DriftShape(heights: [4, 6, 5], columnWidth: 8, groundY: 945), viewportHeight: 945, shadowStrength: 0.5)
    var appended = [DriftVertex](); DriftMesh.append(DriftShape(heights: [4, 6, 5], columnWidth: 8, groundY: 945), viewportHeight: 945, shadowStrength: 0.5, into: &appended)
    let flakes = simulation.flakes.map { FlakeInstance($0) }
    #expect(!garland.wire.isEmpty && !garland.glow.isEmpty && !tree.body.isEmpty && !snowman.isEmpty && !sign.isEmpty)
    #expect(square.count == 30 && !driftVertices.isEmpty && appended.count == driftVertices.count && layout.figuresLeft < layout.figuresRight && !flakes.isEmpty)
    #expect(ShapeMesh.area(of: [SIMD2<Float>(0, 0), SIMD2(10, 0), SIMD2(10, 10)]) == 50)
    #expect(!ShapeMesh.stroke([SIMD2<Float>(0, 0), SIMD2(10, 0)], width: 2, paint: .solid(.rgb(0xFFFFFF))).isEmpty)
    #expect(ShapeMesh.ellipse(center: .zero, radii: SIMD2(4, 4)).count == 24)
    #expect(Countdown(now: Date(), holiday: .christmas, calendar: Calendar(identifier: .gregorian)).ornaments >= 0)
    _ = Countdown(now: Date(), holiday: .christmas, calendar: Calendar(identifier: .gregorian)).isAdvent
    #expect(EventSchedule.events(from: Date(), to: Date(), calendar: Calendar(identifier: .gregorian)).isEmpty)
    var countdownClock = CountdownClock(holiday: .christmas, calendar: Calendar(identifier: .gregorian)); #expect(countdownClock.read(Date()).events.isEmpty && countdownClock.countdown != nil)
    #expect(!SignText.daysTitle(3).isEmpty)
    #expect(SignText.dayCount(for: Countdown(now: Date(), holiday: .christmas, calendar: Calendar(identifier: .gregorian))).count >= 0)
    var fireworks = Fireworks(seed: 1, start: 0, duration: 1, size: SIMD2(100, 100)); fireworks.step(to: 0.5); #expect(!fireworks.isFinished)
    var sleigh = Sleigh(seed: 1, start: 0); sleigh.step(to: 1); #expect(!sleigh.isFinished && Bubble.opacity(age: 1) == 1)
    var events = SceneEvents(seed: 1, size: SIMD2(100, 100)); events.play(.sleigh, at: 0); events.step(to: 1); #expect(events.sleigh != nil)
    #expect(SceneEvents.Show.fireworks(duration: 15).duration == 15 + Fireworks.longestLife && SceneEvents.Show.sleigh.duration == Sleigh.duration)
    #expect(Ornaments.places(tiers: ClassicTheme.tiers, colors: [0xFFFFFF]).count == 24)
    var sceneLabels = SceneLabels(); #expect(sceneLabels.sign(phase: .days(3), holiday: .christmas, greeting: false, boardCenter: nil, boardBuild: 0, layout: layout, look: meshes.signLook) == nil)
    var drift2 = Drift(width: 100); drift2.clearSnow(); #expect(SceneOptions().drawsCharacters && drift2.heights.allSatisfy { $0 == 0 })
    var director = SceneDirector(seed: 1, size: size, time: 0, calendar: Calendar(identifier: .gregorian))
    director.advance(SceneInput(dt: 1.0 / 60, time: 1, drift: drift, wind: 5, intensity: 0.37, pointer: nil, isDark: false, now: Date())); #expect(!director.backShapes.isEmpty)
    #expect(TextRaster.bitmap(for: TextContent(size: SIMD2(4, 4), lines: [], shadow: nil), scale: 1).width == 4)
    var flipped = [ShapeVertex](); ShapeVertex.mirror(&flipped, from: 0, width: 10); #expect(SceneLayout(size: size, corner: .left).mirroredX(0) == size.x && flipped.isEmpty)
    #expect(SnowParameters.calm.fallSpeedScale < SnowParameters.light.fallSpeedScale && SceneOptions(reducesMotion: true).reducesMotion)
    #expect(FlakeLook().shape == .branched)
    #expect(FigureMesh(ThemeFigure(layers: []), unit: 1).isEmpty)
    #expect(!ThemeMeshes(theme: .classic, unit: 1).tree.isEmpty && ThemeID.classic.flakes == FlakeLook())
    #expect(FrostTheme.flakes.shape == .plate)
    #expect(SceneOptions(theme: .frost).theme.flakes.shape == .plate)
    #expect(MelodyID.forHour(4) == .jingleBells && MelodySynth.render(Melody(tempo: 60, notes: [])).count == Int((MelodySynth.ring * MelodySynth.sampleRate).rounded(.up)))
    #expect(!MelodyID.silentNight.melody.notes.isEmpty && MelodyID.silentNight.next == .jingleBells && MelodyID.silentNight.melody.duration > 0)
    #expect(MelodySchedule.fullHour(from: Date(), to: Date(), calendar: Calendar(identifier: .gregorian)) == nil)
    _ = LocalTime(wallClock: WallClock(offset: 0), calendar: Calendar(identifier: .gregorian)).now
    var melodyGate = MelodyGate(); _ = melodyGate.update(shown: true, switchedOn: true)
    let engineParts = EngineParts(); engineParts.advancePhrase(); engineParts.stop(); #expect(engineParts.phrase == 1)
    #expect(Holiday.christmas.dayText(locale: Locale(identifier: "en_US")) == "December 25")
    #expect(DisplayLocale.matching(localization: "en", current: Locale(identifier: "en_GB")).identifier == "en_GB")
    #expect(!Holiday.newYear.title(locale: DisplayLocale.app).isEmpty)
    let screen = ScreenGeometry(displayID: 1, frame: CGRect(x: 0, y: 0, width: 1512, height: 982), visibleFrame: CGRect(x: 0, y: 70, width: 1512, height: 875), scale: 2)
    var screenScene = ScreenScene(geometry: screen, seed: 1, parameters: .moderate, screenCount: 1, options: SceneOptions(), calendar: Calendar(identifier: .gregorian))
    let sceneFrame = screenScene.makeFrame(dt: 1.0 / 60, pointer: .zero, now: Date(), isDark: false); #expect(sceneFrame.flakes.count == screenScene.flakeCount)
}
