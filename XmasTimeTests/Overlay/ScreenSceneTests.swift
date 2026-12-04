import CoreGraphics
import Foundation
import Testing
@testable import XmasTime

private func scene(showsCharacters: Bool) -> ScreenScene {
    let geometry = ScreenGeometry(displayID: 1, frame: CGRect(x: 0, y: 0, width: 1512, height: 982),
                                  visibleFrame: CGRect(x: 0, y: 70, width: 1512, height: 879), scale: 2, safeAreaTop: 0)
    var scene = ScreenScene(geometry: geometry, seed: 7, parameters: .moderate, screenCount: 1, options: SceneOptions(),
                            calendar: Calendar(identifier: .gregorian))
    scene.showsCharacters = showsCharacters
    return scene
}
@Test func theSceneStepsTheSnowWithoutAView() {
    var s = scene(showsCharacters: true)
    var frame = s.makeFrame(dt: 1.0 / 60, pointer: .zero, now: Date(), isDark: false)
    (1..<60).forEach { _ in frame = s.makeFrame(dt: 1.0 / 60, pointer: .zero, now: Date(), isDark: false) }
    #expect(abs(s.simulationTime - 1) < 0.01 && s.flakeCount > 0 && frame.flakes.count == s.flakeCount)
    let nearAlpha = 0.45 + 0.55 * FlakeInstance.nearDepth                     // the alpha of a flake at `nearDepth`
    #expect(frame.flakes.prefix(frame.nearFlakeStart).allSatisfy { $0.alpha < nearAlpha })
    #expect(frame.flakes.dropFirst(frame.nearFlakeStart).allSatisfy { $0.alpha >= nearAlpha - 1e-6 })
    #expect(frame.shadowStrength == SnowFrame.shadowStrength(isDark: false))
}
@Test func theHillComesAndGoesWithTheCharacters() {
    var s = scene(showsCharacters: true)
    let heights = { (s: inout ScreenScene) in s.makeFrame(dt: 0, pointer: .zero, now: Date(), isDark: false).drift?.heights ?? [] }
    #expect((heights(&s).max() ?? 0) > 0)              // the hill stands before any snow settled
    s.showsCharacters = false
    #expect((heights(&s).max() ?? 0) == 0)
    s.showsCharacters = true; s.options.drawsCharacters = false
    #expect((heights(&s).max() ?? 0) == 0)
}
@Test func showsNeedTheCharacters() {
    var s = scene(showsCharacters: false)
    let takenWithout = s.play(.sleigh)                  // `play` is mutating, which `#expect` cannot call
    #expect(!takenWithout)
    s.showsCharacters = true
    let takenWith = s.play(.sleigh)
    #expect(takenWith)
}
