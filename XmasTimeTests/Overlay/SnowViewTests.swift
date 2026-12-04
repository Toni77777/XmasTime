import AppKit
import Metal
import MetalKit
import Testing
@testable import XmasTime

private let a = ScreenGeometry(displayID: 1, frame: CGRect(x: 0, y: 0, width: 1512, height: 982), visibleFrame: CGRect(x: 0, y: 70, width: 1512, height: 875), scale: 2)
private final class TestClock { var now: Date; init(_ now: Date) { self.now = now } }
private func warsaw() -> Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Warsaw")!; return c }
private func at(_ text: String) -> Date {
    let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "Europe/Warsaw")
    f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"; return f.date(from: text)!
}

@Test func frameRateDefaultsToSixty() {
    let defaults = UserDefaults(suiteName: "SnowViewTests")!; defaults.removePersistentDomain(forName: "SnowViewTests")
    #expect(FrameRate.base(from: defaults) == 60)
    defaults.set(30, forKey: FrameRate.baseKey); #expect(FrameRate.base(from: defaults) == 30)
    defaults.set(240, forKey: FrameRate.baseKey); #expect(FrameRate.base(from: defaults) == 60)
    defaults.removePersistentDomain(forName: "SnowViewTests")
}
@Suite(.enabled(if: MTLCreateSystemDefaultDevice() != nil)) struct SnowViewWithDevice {
    func view(_ g: ScreenGeometry, _ p: SnowParameters = .moderate) throws -> SnowView {
        SnowView(geometry: g, renderer: try #require(SnowRenderer(device: MTLCreateSystemDefaultDevice())), seed: 1, parameters: p, screenCount: 1)
    }
    @Test func usesTheOverlayAndTheBudget() throws {
        let v = try view(a)
        #expect(v.flakeCount == 191 && v.preferredFramesPerSecond == 60)
    }
    @Test func menuBarChangeResizesInPlace() throws {
        let v = try view(a)
        var noMenuBar = a; noMenuBar.visibleFrame = CGRect(x: 0, y: 70, width: 1512, height: 912)   // the overlay becomes 1512 x 982
        v.update(geometry: noMenuBar)
        #expect(v.flakeCount == 191)     // a rebuild would have created 199 for the taller area
    }
    @Test func appearanceSetsTheShadow() throws {
        let v = try view(a)
        v.appearance = NSAppearance(named: .darkAqua); #expect(v.shadowStrength == SnowFrame.shadowStrengthDark)
        v.appearance = NSAppearance(named: .aqua); #expect(v.shadowStrength == SnowFrame.shadowStrengthLight)
    }
    @Test func theMainScreenShowsTheWholeScene() throws {
        let v = try view(a); v.showsCharacters = true
        let frame = v.makeFrame(dt: 1.0 / 60)
        #expect(!frame.backShapes.isEmpty && !frame.sceneShapes.isEmpty && !frame.glowShapes.isEmpty)
        #expect(frame.nearFlakeStart > 0 && frame.nearFlakeStart < frame.flakes.count && frame.viewportPoints == SIMD2<Float>(1512, 945))
        #expect(frame.sceneShapes.map(\.position.x).min()! > 1512 - 420 * (945.0 / 690))        // everything sits in the right corner
    }
    @Test func theStaticSceneIsBuiltOnce() throws {
        let v = try view(a); v.showsCharacters = true
        let first = v.makeFrame(dt: 1.0 / 60)
        (0..<5).forEach { _ in _ = v.makeFrame(dt: 0) }
        #expect(v.sceneCache.rebuilds == 1 && v.makeFrame(dt: 0).sceneShapes == first.sceneShapes)
        let other = try view(a)
        _ = other.makeFrame(dt: 1.0 / 60)
        #expect(other.sceneCache.rebuilds == 0)                    // a screen without the characters builds nothing
    }
    @Test func otherScreensShowOnlyTheGarland() throws {
        let v = try view(a)
        let frame = v.makeFrame(dt: 1.0 / 60)
        #expect(!frame.backShapes.isEmpty && frame.sceneShapes.isEmpty && frame.glowShapes.count == 42 * 3 * 16)   // 14 spans at this height, a fan of 16 segments per bulb
    }
    @Test func glowBlendingFollowsTheAppearance() throws {
        let v = try view(a)
        v.appearance = NSAppearance(named: .darkAqua); #expect(v.makeFrame(dt: 1.0 / 60).glowIsAdditive)
        v.appearance = NSAppearance(named: .aqua); #expect(v.makeFrame(dt: 1.0 / 60).glowIsAdditive == false)
    }
    /// A view whose pointer rests at `global`, in AppKit global coordinates.
    func view(_ g: ScreenGeometry, pointer global: CGPoint, parameters: SnowParameters = .moderate) throws -> SnowView {
        SnowView(geometry: g, renderer: try #require(SnowRenderer(device: MTLCreateSystemDefaultDevice())), seed: 1,
                 parameters: parameters, screenCount: 1, pointer: { global })
    }
    @Test func thePointerReachesTheGarlandAndTheSnowman() throws {
        let away = CGPoint(x: -10_000, y: -10_000)
        let layout = SceneLayout(size: a.overlaySize), anchors = Garland.anchors(layout: layout)
        let spanMiddle = (anchors[3].x + anchors[4].x) / 2
        let inMenuBar = try view(a, pointer: CGPoint(x: CGFloat(spanMiddle), y: a.overlayFrame.maxY + 15))
        let withoutPointer = try view(a, pointer: away)
        var lifted = inMenuBar.makeFrame(dt: 1.0 / 60), resting = withoutPointer.makeFrame(dt: 1.0 / 60)
        (1..<10).forEach { _ in lifted = inMenuBar.makeFrame(dt: 1.0 / 60); resting = withoutPointer.makeFrame(dt: 1.0 / 60) }
        #expect(lifted.backShapes != resting.backShapes)

        let head = Snowman.body(layout: layout, drift: Drift(width: layout.size.x, seed: 1)).head
        let nearHead = CGPoint(x: CGFloat(head.x + 60), y: a.overlayFrame.maxY - CGFloat(head.y - 40))
        let watching = try view(a, pointer: nearHead), alone = try view(a, pointer: away)
        watching.showsCharacters = true; alone.showsCharacters = true
        var looking = watching.makeFrame(dt: 1.0 / 60), ahead = alone.makeFrame(dt: 1.0 / 60)
        (1..<10).forEach { _ in looking = watching.makeFrame(dt: 1.0 / 60); ahead = alone.makeFrame(dt: 1.0 / 60) }
        #expect(looking.sceneShapes != ahead.sceneShapes)
    }
    @Test func settlingMeltsTheSnowCaps() throws {
        let v = try view(a, pointer: CGPoint(x: -10_000, y: -10_000), parameters: .blizzard); v.showsCharacters = true
        (0..<40).forEach { _ in _ = v.makeFrame(dt: 0.5) }
        let snowy = v.makeFrame(dt: 0.5)
        v.settleScene(seconds: 3600)
        #expect(v.makeFrame(dt: 0).sceneShapes.count < snowy.sceneShapes.count)
    }
    @Test func aPausedFrameChangesNothing() throws {
        let v = try view(a, pointer: CGPoint(x: -10_000, y: -10_000)); v.showsCharacters = true
        (0..<5).forEach { _ in _ = v.makeFrame(dt: 1.0 / 60) }
        let first = v.makeFrame(dt: 0), second = v.makeFrame(dt: 0)
        #expect(!first.sceneShapes.isEmpty)
        #expect(first.backShapes == second.backShapes && first.sceneShapes == second.sceneShapes && first.glowShapes == second.glowShapes)
    }
    @Test func narrowAreasDropTheCharacters() throws {
        var narrow = a; narrow.visibleFrame = CGRect(x: 0, y: 70, width: 500, height: 875); narrow.frame.size.width = 500
        let v = try view(narrow); v.showsCharacters = true
        #expect(v.makeFrame(dt: 1.0 / 60).sceneShapes.isEmpty)
    }
    @Test func theCharactersStandOnAHillAboveTheDock() throws {
        let v = try view(a); v.showsCharacters = true
        let frame = v.makeFrame(dt: 0)
        let u: Float = 945.0 / 690, column = Int((1512 - 215 * u) / 8)             // the column under the tree
        #expect(abs((frame.drift?.heights[column] ?? 0) - (70 + 87 * u)) < 0.5)
        #expect(frame.sceneShapes.map(\.position.y).max()! <= 945 - 70)            // no part of the characters reaches below the Dock's top edge
        #expect((try view(a).makeFrame(dt: 0).drift?.heights ?? []).allSatisfy { $0 == 0 })     // a screen without the characters has no hill
        v.showsCharacters = false
        #expect((v.makeFrame(dt: 0).drift?.heights ?? []).allSatisfy { $0 == 0 })               // and it goes when the characters go
    }
    @Test func theHillFollowsTheDock() throws {
        let v = try view(a); v.showsCharacters = true
        let u: Float = 945.0 / 690, column = Int((1512 - 215 * u) / 8)
        var taller = a; taller.visibleFrame = CGRect(x: 0, y: 100, width: 1512, height: 845)
        v.update(geometry: taller)
        #expect(abs((v.makeFrame(dt: 0).drift?.heights[column] ?? 0) - (100 + 87 * u)) < 0.5)
        var hidden = a; hidden.visibleFrame = CGRect(x: 0, y: 0, width: 1512, height: 945)
        v.update(geometry: hidden)
        #expect(abs((v.makeFrame(dt: 0).drift?.heights[column] ?? 0) - 87 * u) < 0.5)           // no Dock at the bottom: the hill alone
    }
    @Test func theHillFollowsTheCorner() throws {
        let v = try view(a); v.showsCharacters = true
        let u: Float = 945.0 / 690, column = Int((1512 - 215 * u) / 8), mirrored = Int((215 * u) / 8)
        v.options.corner = .left
        let heights = try #require(v.makeFrame(dt: 0).drift?.heights)
        #expect(abs(heights[mirrored] - (70 + 87 * u)) < 0.5 && heights[column] < 1)
    }
    private func sceneView(_ clock: TestClock) throws -> SnowView {
        let v = SnowView(geometry: a, renderer: try #require(SnowRenderer(device: MTLCreateSystemDefaultDevice())), seed: 1,
                         parameters: .moderate, screenCount: 1, pointer: { CGPoint(x: -5000, y: -5000) },
                         calendar: warsaw(), wallClock: { clock.now })
        v.showsCharacters = true
        return v
    }
    @Test func theSignCountsDownOnTheMainScreen() throws {
        let labels = try sceneView(TestClock(at("2026-12-02T12:00:00"))).makeFrame(dt: 1.0 / 60).labels
        #expect(labels.count == 1 && labels[0].content.lines.map(\.text) == ["23 days", "until Christmas"])
        #expect(try view(a).makeFrame(dt: 1.0 / 60).labels.isEmpty)
    }
    @Test func ornamentsAndGiftsFollowTheDate() throws {
        let teal = SIMD4<Float>.rgb(0x2A9D8F)
        let first = try sceneView(TestClock(at("2026-12-01T12:00:00"))).makeFrame(dt: 1.0 / 60)
        let before = try sceneView(TestClock(at("2026-12-20T12:00:00"))).makeFrame(dt: 1.0 / 60)
        let after = try sceneView(TestClock(at("2026-12-21T12:00:00"))).makeFrame(dt: 1.0 / 60)
        #expect(!first.sceneShapes.contains { $0.colorA == teal } && !before.sceneShapes.contains { $0.colorA == teal })
        #expect(after.sceneShapes.contains { $0.colorA == teal } && after.sceneShapes.count > first.sceneShapes.count)
    }
    @Test func newYearMidnightStartsTheFireworksAndTheGreeting() throws {
        let clock = TestClock(at("2026-12-31T23:59:59"))
        let v = try sceneView(clock)
        _ = v.makeFrame(dt: 1.0 / 60)
        let before = v.makeFrame(dt: 1.0 / 60)
        clock.now = at("2027-01-01T00:00:00") + 0.5
        var frame = v.makeFrame(dt: 1.0 / 60)
        (0..<30).forEach { _ in clock.now += 1.0 / 60; frame = v.makeFrame(dt: 1.0 / 60) }
        #expect(frame.glowShapes.count > before.glowShapes.count + 1000)      // a burst of 80 streaks is 1440 vertices
        #expect(frame.labels[0].content.lines.map(\.text) == ["Happy New Year!"])
    }
    @Test func aLongPauseAcrossMidnightStartsNothing() throws {
        let clock = TestClock(at("2026-12-31T23:59:00"))
        let v = try sceneView(clock)
        let before = v.makeFrame(dt: 1.0 / 60)
        clock.now = at("2027-01-01T00:05:00")
        var frame = v.makeFrame(dt: 1.0 / 60)
        (0..<30).forEach { _ in clock.now += 1.0 / 60; frame = v.makeFrame(dt: 1.0 / 60) }
        #expect(frame.glowShapes.count < before.glowShapes.count + 1000 && frame.eventShapes.isEmpty)
    }
    @Test func theSleighComesOnTheHour() throws {
        let clock = TestClock(at("2026-12-03T13:59:59"))
        let v = try sceneView(clock)
        #expect(v.makeFrame(dt: 1.0 / 60).eventShapes.isEmpty)
        clock.now = at("2026-12-03T14:00:00") + 0.2
        var frame = v.makeFrame(dt: 1.0 / 60)
        (0..<60).forEach { _ in clock.now += 1.0 / 60; frame = v.makeFrame(dt: 1.0 / 60) }
        #expect(!frame.eventShapes.isEmpty)
    }
    @Test func theHourOutlastsAShortStallButNotAJump() throws {
        let clock = TestClock(at("2026-12-03T13:59:58"))
        let v = try sceneView(clock)
        _ = v.makeFrame(dt: 1.0 / 60)                        // the schedule is checked at 13:59:58.0
        clock.now += 0.9
        _ = v.makeFrame(dt: 1.0 / 60)                        // 13:59:58.9, the same second
        clock.now += 1.5                                      // the frames stall for 1.5 s, past 14:00
        var frame = v.makeFrame(dt: 1.0 / 60)
        (0..<60).forEach { _ in clock.now += 1.0 / 60; frame = v.makeFrame(dt: 1.0 / 60) }
        #expect(!frame.eventShapes.isEmpty)                   // the sleigh still comes

        let jumping = TestClock(at("2026-12-03T14:59:58") + 0.9)
        let w = try sceneView(jumping)
        _ = w.makeFrame(dt: 1.0 / 60)
        jumping.now += 3                                      // a jump of 3 s, past 15:00
        var after = w.makeFrame(dt: 1.0 / 60)
        (0..<60).forEach { _ in jumping.now += 1.0 / 60; after = w.makeFrame(dt: 1.0 / 60) }
        #expect(after.eventShapes.isEmpty)                    // fires nothing
    }
    @Test func midnightPopsTheNewOrnament() throws {
        let clock = TestClock(at("2026-12-02T23:59:59"))
        let v = try sceneView(clock)
        _ = v.makeFrame(dt: 1.0 / 60)
        let built = v.sceneCache.rebuilds
        clock.now = at("2026-12-03T00:00:00") + 0.2
        _ = v.makeFrame(dt: 1.0 / 60)
        (0..<30).forEach { _ in clock.now += 1.0 / 60; _ = v.makeFrame(dt: 1.0 / 60) }        // 0.5 s into the 0.6 s pop
        #expect(v.sceneCache.rebuilds == built)                   // the popping ornament is drawn outside the cache
        (0..<12).forEach { _ in clock.now += 1.0 / 60; _ = v.makeFrame(dt: 1.0 / 60) }        // 0.7 s: the pop has ended
        #expect(v.sceneCache.rebuilds == built + 1)               // and the cache now holds the new ornament
    }
    @Test func christmasMidnightBoostsTheLights() throws {
        /// The frame after 1.5 s of frames, on a view whose wall clock starts at `start` and, unless nil, jumps to `jump`.
        func frame(from start: String, jumpingTo jump: Date?) throws -> SnowFrame {
            let clock = TestClock(at(start))
            let v = try sceneView(clock)
            var frame = v.makeFrame(dt: 1.0 / 60)
            if let jump { clock.now = jump }
            (0..<91).forEach { _ in clock.now += 1.0 / 60; frame = v.makeFrame(dt: 1.0 / 60) }
            return frame
        }
        let christmas = try frame(from: "2026-12-24T23:59:59", jumpingTo: at("2026-12-25T00:00:00") + 0.2)
        let noon = try frame(from: "2026-12-25T12:00:00", jumpingTo: nil)
        let eve = try frame(from: "2026-12-23T23:59:59", jumpingTo: at("2026-12-24T00:00:00") + 0.2)
        #expect(christmas.glowShapes.count > noon.glowShapes.count)
        #expect(christmas.glowShapes.count > eve.glowShapes.count)      // the sleigh's sparks come at every midnight, the flare only at Christmas
    }
    @Test func theBubbleShowsForNineSeconds() throws {
        let v = try sceneView(TestClock(at("2026-12-03T10:00:00")))
        _ = v.makeFrame(dt: 1.0 / 60)
        #expect(!v.play(.bubble))                                 // a paused view takes no show
        v.isRunning = true
        #expect(v.play(.bubble))
        #expect(v.makeFrame(dt: 1).labels.count == 2)
        #expect(v.makeFrame(dt: 8.5).labels.count == 1)
        v.isRunning = false
    }
    @Test func theSignLabelIsKeptBetweenFrames() throws {
        let v = try sceneView(TestClock(at("2026-12-02T12:00:00")))
        let first = v.makeFrame(dt: 1.0 / 60).labels[0]
        let second = v.makeFrame(dt: 1.0 / 60).labels[0]
        #expect(first == second && v.signLabelBuilds == 1)
    }
    @Test func losingTheCharactersStopsTheShows() throws {
        let v = try sceneView(TestClock(at("2026-12-03T10:00:00")))
        _ = v.makeFrame(dt: 1.0 / 60)
        v.isRunning = true
        #expect(v.play(.sleigh))
        _ = v.makeFrame(dt: 0.5)
        v.showsCharacters = false
        v.showsCharacters = true
        #expect(v.makeFrame(dt: 1.0 / 60).eventShapes.isEmpty)
        v.isRunning = false
    }
    @Test func theSnowIgnoresThePointerWhenAskedTo() throws {
        let center = CGPoint(x: 756, y: 500)
        let pushed = try view(a, pointer: center), still = try view(a, pointer: center), away = try view(a, pointer: CGPoint(x: -10_000, y: -10_000))
        still.options.avoidsPointer = false
        var p = pushed.makeFrame(dt: 1.0 / 60), s = still.makeFrame(dt: 1.0 / 60), w = away.makeFrame(dt: 1.0 / 60)
        (0..<120).forEach { _ in p = pushed.makeFrame(dt: 1.0 / 60); s = still.makeFrame(dt: 1.0 / 60); w = away.makeFrame(dt: 1.0 / 60) }
        #expect(s.flakes == w.flakes && p.flakes != w.flakes)
    }
    @Test func reducedMotionLetsTheFlakesFallPastThePointer() throws {
        let center = CGPoint(x: 756, y: 500)
        let calm = try view(a, pointer: center), away = try view(a, pointer: CGPoint(x: -10_000, y: -10_000))
        calm.options.reducesMotion = true
        var c = calm.makeFrame(dt: 1.0 / 60), w = away.makeFrame(dt: 1.0 / 60)
        (0..<120).forEach { _ in c = calm.makeFrame(dt: 1.0 / 60); w = away.makeFrame(dt: 1.0 / 60) }
        #expect(c.flakes == w.flakes)
    }
    @Test func withoutTheTreeAndSnowmanTheHillGoes() throws {
        let v = try view(a); v.showsCharacters = true
        v.options.drawsCharacters = false
        #expect((v.makeFrame(dt: 0).drift?.heights ?? []).allSatisfy { $0 == 0 })
        v.options.drawsCharacters = true
        #expect((v.makeFrame(dt: 0).drift?.heights ?? []).contains { $0 > 0 })
    }
    @Test func framesCarryTheThemesFlakes() throws {
        let v = try view(a)
        #expect(v.makeFrame(dt: 1.0 / 60).flakeLook == FlakeLook())
        v.options.theme = .frost
        #expect(v.makeFrame(dt: 1.0 / 60).flakeLook == FrostTheme.flakes)
    }
    @Test func aViewMadeWithAThemeDrawsItsFlakesFromTheFirstFrame() throws {
        let v = SnowView(geometry: a, renderer: try #require(SnowRenderer(device: MTLCreateSystemDefaultDevice())), seed: 1,
                         parameters: .moderate, screenCount: 1, options: SceneOptions(theme: .frost))
        #expect(v.makeFrame(dt: 1.0 / 60).flakeLook == FrostTheme.flakes)
    }
}
