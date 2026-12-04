import Foundation
import simd
import Testing
@testable import XmasTime

private func warsaw() -> Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Warsaw")!; return c }
private func at(_ text: String) -> Date {
    let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "Europe/Warsaw")
    f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"; return f.date(from: text)!
}
private func director(size: SIMD2<Float> = SIMD2(1512, 945), options: SceneOptions = SceneOptions()) -> SceneDirector {
    SceneDirector(seed: 1, size: size, time: 0, options: options, calendar: warsaw())
}
private func input(time: Double = 0, now: Date, size: SIMD2<Float> = SIMD2(1512, 945)) -> SceneInput {
    SceneInput(dt: 1.0 / 60, time: time, drift: Drift(width: size.x, seed: 1), wind: 5, intensity: 0.37, pointer: nil, isDark: false, now: now)
}

@Test func theDirectorBuildsTheWholeSceneWithoutAView() {
    var scene = director(); scene.showsCharacters = true
    scene.advance(input(now: at("2026-12-02T12:00:00")))
    #expect(!scene.backShapes.isEmpty && !scene.sceneShapes.isEmpty && !scene.glowShapes.isEmpty)
    #expect(scene.labels.count == 1 && scene.labels[0].content.lines.map(\.text) == ["23 days", "until Christmas"])
    #expect(scene.cache.rebuilds == 1)
}
@Test func withoutTheCharactersOnlyTheGarlandIsBuilt() {
    var scene = director()
    scene.advance(input(now: at("2026-12-02T12:00:00")))
    #expect(!scene.backShapes.isEmpty && scene.sceneShapes.isEmpty && scene.labels.isEmpty && scene.cache.rebuilds == 0)
}
@Test func aShowNeedsTheCharactersAndRoomForThem() {
    var scene = director()
    let withoutCharacters = scene.play(.sleigh, at: 0)
    #expect(!withoutCharacters)
    var narrow = director(size: SIMD2(500, 945)); narrow.showsCharacters = true
    let narrowBubble = narrow.play(.bubble, at: 0), narrowSleigh = narrow.play(.sleigh, at: 0)
    #expect(!narrowBubble && narrowSleigh)                      // the sleigh flies over any width
    scene.showsCharacters = true
    let bubble = scene.play(.bubble, at: 0)
    #expect(bubble)
}
@Test func losingTheCharactersEndsTheShows() {
    let morning = at("2026-12-03T10:00:00")
    var scene = director(); scene.showsCharacters = true
    scene.advance(input(now: morning))
    let taken = scene.play(.sleigh, at: 0)
    scene.advance(input(time: 0.5, now: morning))
    #expect(taken && !scene.eventShapes.isEmpty)
    scene.showsCharacters = false
    scene.showsCharacters = true
    scene.advance(input(time: 0.6, now: morning))
    #expect(scene.eventShapes.isEmpty)
}
@Test func theHourStartsTheSleigh() {
    var scene = director(); scene.showsCharacters = true
    scene.advance(input(time: 0, now: at("2026-12-03T13:59:59")))
    #expect(scene.eventShapes.isEmpty)
    var time = 1.0 / 60, now = at("2026-12-03T14:00:00") + 0.2
    scene.advance(input(time: time, now: now))
    (0..<60).forEach { _ in time += 1.0 / 60; now += 1.0 / 60; scene.advance(input(time: time, now: now)) }
    #expect(!scene.eventShapes.isEmpty)
}

@Test func withoutTheTreeAndSnowmanTheShowsStillFly() {
    var scene = director(options: SceneOptions(drawsCharacters: false)); scene.showsCharacters = true
    scene.advance(input(now: at("2026-12-02T12:00:00")))
    #expect(scene.sceneShapes.isEmpty && scene.labels.isEmpty && !scene.backShapes.isEmpty && scene.cache.rebuilds == 0)
    let sleigh = scene.play(.sleigh, at: 0), bubble = scene.play(.bubble, at: 0), flare = scene.play(.starFlare, at: 0)
    #expect(sleigh && !bubble && !flare)
}
@Test func withoutTheSignThereIsNoBoardAndNoText() {
    var with = director(), without = director(options: SceneOptions(showsSign: false))
    with.showsCharacters = true; without.showsCharacters = true
    with.advance(input(now: at("2026-12-02T12:00:00"))); without.advance(input(now: at("2026-12-02T12:00:00")))
    #expect(without.labels.isEmpty && without.sceneShapes.count < with.sceneShapes.count && !without.sceneShapes.isEmpty)
}
@Test func withoutTheGarlandNothingHangsAlongTheTop() {
    var scene = director(options: SceneOptions(showsGarland: false))
    scene.advance(input(now: at("2026-12-02T12:00:00")))
    #expect(scene.backShapes.isEmpty && scene.glowShapes.isEmpty)
}
@Test func theHourlySleighCanBeSwitchedOff() {
    var scene = director(options: SceneOptions(hourlySleigh: false)); scene.showsCharacters = true
    scene.advance(input(time: 0, now: at("2026-12-03T13:59:59")))
    var time = 1.0 / 60, now = at("2026-12-03T14:00:00") + 0.2
    scene.advance(input(time: time, now: now))
    (0..<60).forEach { _ in time += 1.0 / 60; now += 1.0 / 60; scene.advance(input(time: time, now: now)) }
    #expect(scene.eventShapes.isEmpty)
    let taken = scene.play(.sleigh, at: time)
    (0..<60).forEach { _ in time += 1.0 / 60; now += 1.0 / 60; scene.advance(input(time: time, now: now)) }
    #expect(taken && !scene.eventShapes.isEmpty)
}
@Test func showsStartedByHandKeepTheSignsText() {
    let noon = at("2026-12-04T12:00:00")
    var scene = director(); scene.showsCharacters = true
    scene.advance(input(now: noon))
    let builds = scene.signLabelBuilds
    let fireworks = scene.play(.fireworks(duration: SceneEvents.menuFireworks), at: 0), sleigh = scene.play(.sleigh, at: 0)
    scene.advance(input(time: 3, now: noon + 3))
    #expect(fireworks && sleigh && !scene.eventShapes.isEmpty)
    #expect(scene.labels.map { $0.content.lines.map(\.text) } == [["21 days", "until Christmas"]] && scene.signLabelBuilds == builds)
}
@Test func theNewYearsMidnightFireworksBringTheGreeting() {
    var scene = director(); scene.showsCharacters = true
    scene.advance(input(time: 0, now: at("2026-12-31T23:59:59")))
    #expect(scene.labels.first?.content.lines.map(\.text) == ["359 days", "until Christmas"])
    scene.advance(input(time: 1, now: at("2027-01-01T00:00:00") + 0.2))
    #expect(scene.labels.first?.content.lines.map(\.text) == ["Happy New Year!"])
}
@Test func aNewHolidayChangesTheSign() {
    var scene = director(); scene.showsCharacters = true
    scene.advance(input(now: at("2026-12-02T12:00:00")))
    scene.options.holiday = .newYear
    scene.advance(input(time: 0.1, now: at("2026-12-02T12:00:00") + 0.1))
    #expect(scene.labels[0].content.lines.map(\.text) == ["30 days", "until New Year"])
}
@Test func theLeftCornerMirrorsTheCharacters() {
    var right = director(), left = director(options: SceneOptions(corner: .left))
    right.showsCharacters = true; left.showsCharacters = true
    let now = at("2026-12-02T12:00:00")
    right.advance(input(now: now)); left.advance(input(now: now))
    let u: Float = 945.0 / 690
    #expect(left.sceneShapes.count == right.sceneShapes.count && left.sceneShapes.map(\.position.x).max()! < 420 * u)
    #expect(abs(left.labels[0].center.x - (1512 - right.labels[0].center.x)) < 0.001 && left.labels[0].angle == -right.labels[0].angle)
    left.options.corner = .right
    left.advance(input(time: 0, now: now))
    #expect(left.sceneShapes.map(\.position.x).min()! > 1512 - 420 * u && left.cache.rebuilds == 2)   // back in the right corner, rebuilt once
}
@Test func aNewHeightRebuildsTheFiguresForItsUnit() {
    var scene = director(size: SIMD2(1512, 945)); scene.showsCharacters = true
    scene.advance(input(time: 0, now: at("2026-12-02T12:00:00")))
    let builds = scene.cache.rebuilds
    scene.size = SIMD2(1512, 700)
    scene.advance(input(time: 1.0 / 60, now: at("2026-12-02T12:00:00"), size: SIMD2(1512, 700)))
    #expect(scene.meshes.unit == SceneLayout(size: SIMD2(1512, 700)).unit && scene.cache.rebuilds == builds + 1)
}
@Test func switchingTheThemeDuringAShowKeepsTheShow() {
    var scene = director(), twin = director()                             // the twin keeps Classic through the same frames
    scene.showsCharacters = true; twin.showsCharacters = true
    scene.advance(input(time: 0, now: at("2026-12-02T12:30:00"))); twin.advance(input(time: 0, now: at("2026-12-02T12:30:00")))
    let taken = scene.play(.sleigh, at: 0), twinTaken = twin.play(.sleigh, at: 0)
    #expect(taken && twinTaken)
    scene.advance(input(time: 4, now: at("2026-12-02T12:30:04"))); twin.advance(input(time: 4, now: at("2026-12-02T12:30:04")))   // the sleigh is mid-crossing
    let classic = scene.sceneShapes, builds = scene.cache.rebuilds, labels = scene.signLabelBuilds
    scene.options.theme = .frost
    scene.advance(input(time: 4 + 1.0 / 60, now: at("2026-12-02T12:30:04"))); twin.advance(input(time: 4 + 1.0 / 60, now: at("2026-12-02T12:30:04")))
    #expect(!scene.eventShapes.isEmpty && scene.eventShapes == twin.eventShapes)   // the same show goes on: events are not themed
    #expect(scene.sceneShapes != classic && scene.meshes.theme == .frost)
    #expect(scene.cache.rebuilds == builds + 1 && scene.signLabelBuilds == labels + 1)
    scene.options.theme = .frost
    scene.advance(input(time: 4 + 2.0 / 60, now: at("2026-12-02T12:30:04"))); twin.advance(input(time: 4 + 2.0 / 60, now: at("2026-12-02T12:30:04")))
    #expect(scene.cache.rebuilds == builds + 1 && scene.eventShapes == twin.eventShapes)
}
@Test func aThemeChosenWhileHiddenShowsOnTheNextFrame() {
    var hidden = director(), fresh = director(options: SceneOptions(theme: .frost))
    hidden.options.theme = .frost
    hidden.showsCharacters = true; fresh.showsCharacters = true
    hidden.advance(input(time: 0, now: at("2026-12-02T12:30:00"))); fresh.advance(input(time: 0, now: at("2026-12-02T12:30:00")))
    #expect(hidden.sceneShapes == fresh.sceneShapes && hidden.backShapes == fresh.backShapes && hidden.labels == fresh.labels)
}
@Test func theSignsTextTakesTheThemesColours() throws {
    var scene = director(); scene.showsCharacters = true
    scene.advance(input(time: 0, now: at("2026-12-02T12:30:00")))
    let classic = try #require(scene.labels.first)
    scene.options.theme = .frost
    scene.advance(input(time: 1.0 / 60, now: at("2026-12-02T12:30:00")))
    let frost = try #require(scene.labels.first)
    #expect(!frost.content.lines.isEmpty && frost.content.lines.allSatisfy { $0.style.color == FrostTheme.colors.signText })
    #expect(frost.content.shadow?.color == FrostTheme.colors.signShadow && frost.angle == FrostTheme.sign.tilt)
    #expect(classic.content.lines.first?.style.color == ClassicTheme.colors.signText && classic.content.shadow?.color == ClassicTheme.colors.signShadow)
}
@Test func theChosenPaletteReachesTheGarland() {
    var multi = director(), warm = director(options: SceneOptions(lights: LightSettings(palette: .warm)))
    multi.advance(input(now: at("2026-12-02T12:00:00"))); warm.advance(input(now: at("2026-12-02T12:00:00")))
    #expect(multi.glowShapes.count == warm.glowShapes.count && multi.glowShapes != warm.glowShapes)
}
@Test func theFiguresFadeUnderThePointerAboveWindows() {
    let u: Float = 945.0 / 690, onTree = SIMD2<Float>(1512 - 215 * u, 945 - 150 * u), aside = SIMD2<Float>(100, 400)
    func opacity(_ pointer: SIMD2<Float>, fades: Bool, corner: SceneCorner = .right) -> Float {
        var scene = director(options: SceneOptions(corner: corner, fadesUnderPointer: fades)); scene.showsCharacters = true
        var time = 0.0
        (0..<30).forEach { _ in
            time += 1.0 / 60
            scene.advance(SceneInput(dt: 1.0 / 60, time: time, drift: Drift(width: 1512, seed: 1), wind: 5, intensity: 0.37, pointer: pointer, isDark: false, now: at("2026-12-02T12:00:00")))
        }
        return scene.sceneOpacity
    }
    #expect(abs(opacity(onTree, fades: true) - SceneDirector.fadedOpacity) < 0.02 && opacity(aside, fades: true) == 1 && opacity(onTree, fades: false) == 1)
    #expect(abs(opacity(SIMD2(215 * u, 945 - 150 * u), fades: true, corner: .left) - SceneDirector.fadedOpacity) < 0.02)
}
@Test func reducedMotionIgnoresThePointer() {
    let anchor = Garland.anchors(layout: SceneLayout(size: SIMD2(1512, 945)))[1]
    func shapes(pointer: SIMD2<Float>?) -> ([ShapeVertex], [ShapeVertex]) {
        var scene = director(options: SceneOptions(reducesMotion: true)); scene.showsCharacters = true
        var time = 0.0
        (0..<30).forEach { _ in
            time += 1.0 / 60
            scene.advance(SceneInput(dt: 1.0 / 60, time: time, drift: Drift(width: 1512, seed: 1), wind: 5, intensity: 0.37, pointer: pointer, isDark: false, now: at("2026-12-02T12:00:00")))
        }
        return (scene.backShapes, scene.sceneShapes)                      // the garland's lift and the snowman's gaze
    }
    #expect(shapes(pointer: anchor + SIMD2(0, 30)) == shapes(pointer: nil))
}
@Test func reducedMotionHangsTheGarlandStill() {
    func garland(reducesMotion: Bool, time: Double, wind: Float) -> (wire: [SIMD2<Float>], glow: [ShapeVertex]) {
        var scene = director(options: SceneOptions(reducesMotion: reducesMotion))      // no characters: only the garland
        scene.advance(SceneInput(dt: 1.0 / 60, time: time, drift: Drift(width: 1512, seed: 1), wind: wind, intensity: 0.37, pointer: nil, isDark: false, now: at("2026-12-02T12:00:00")))
        return (scene.backShapes.map(\.position), scene.glowShapes)
    }
    let early = garland(reducesMotion: true, time: 0, wind: 0), late = garland(reducesMotion: true, time: 3.7, wind: 20)
    #expect(!early.wire.isEmpty && early.wire == late.wire && early.glow != late.glow)      // the lights keep their pattern
    #expect(garland(reducesMotion: false, time: 0, wind: 0).wire != garland(reducesMotion: false, time: 3.7, wind: 20).wire)
}
@Test func reducedMotionStillFadesTheFiguresAboveWindows() {
    let u: Float = 945.0 / 690, onTree = SIMD2<Float>(1512 - 215 * u, 945 - 150 * u)
    var scene = director(options: SceneOptions(fadesUnderPointer: true, reducesMotion: true)); scene.showsCharacters = true
    var time = 0.0
    (0..<30).forEach { _ in
        time += 1.0 / 60
        scene.advance(SceneInput(dt: 1.0 / 60, time: time, drift: Drift(width: 1512, seed: 1), wind: 5, intensity: 0.37, pointer: onTree, isDark: false, now: at("2026-12-02T12:00:00")))
    }
    #expect(abs(scene.sceneOpacity - SceneDirector.fadedOpacity) < 0.02)  // a fade moves nothing
}
@Test func reducedMotionPlaysNoSleighFireworksOrFlare() {
    var scene = director(options: SceneOptions(reducesMotion: true)); scene.showsCharacters = true
    scene.advance(input(time: 0, now: at("2026-12-03T13:59:59")))
    let sleigh = scene.play(.sleigh, at: 0), fireworks = scene.play(.fireworks(duration: 5), at: 0), flare = scene.play(.starFlare, at: 0)
    let bubble = scene.play(.bubble, at: 0)
    var time = 1.0 / 60, now = at("2026-12-03T14:00:00") + 0.2
    scene.advance(input(time: time, now: now))
    (0..<60).forEach { _ in time += 1.0 / 60; now += 1.0 / 60; scene.advance(input(time: time, now: now)) }
    #expect(!sleigh && !fireworks && !flare && bubble && scene.eventShapes.isEmpty)
}
@Test func reducedMotionEndsARunningSleighFireworksAndFlare() {
    let now = at("2026-12-03T10:30:00")
    var scene = director(), twin = director()                             // the twin plays only the bubble
    scene.showsCharacters = true; twin.showsCharacters = true
    scene.advance(input(now: now)); twin.advance(input(now: now))
    // The New Year's fireworks, so the sign shows their greeting while they run.
    let taken = scene.play(.sleigh, at: 0) && scene.play(.fireworks(duration: 5, newYear: true), at: 0) && scene.play(.starFlare, at: 0)
    _ = scene.play(.bubble, at: 0); _ = twin.play(.bubble, at: 0)
    scene.advance(input(time: 0.5, now: now)); twin.advance(input(time: 0.5, now: now))
    #expect(taken && !scene.eventShapes.isEmpty && scene.glowShapes != twin.glowShapes && scene.labels != twin.labels)
    scene.options.reducesMotion = true; twin.options.reducesMotion = true
    scene.advance(input(time: 0.6, now: now)); twin.advance(input(time: 0.6, now: now))
    #expect(scene.eventShapes.isEmpty && scene.glowShapes == twin.glowShapes && scene.sceneShapes == twin.sceneShapes)
    #expect(scene.labels == twin.labels && scene.labels.count == 2)       // the sign and the bubble, which goes on
}
