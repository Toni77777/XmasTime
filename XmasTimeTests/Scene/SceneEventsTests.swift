import Testing
@testable import XmasTime

@Test func showsStartAndEnd() {
    var e = SceneEvents(seed: 1, size: SIMD2(1512, 945))
    e.play(.bubble, at: 10); e.play(.sleigh, at: 10); e.play(.starFlare, at: 10); e.play(.ornamentPop, at: 10)
    #expect(abs(e.popAge(at: 10.3)! - 0.3) < 1e-9)
    e.step(to: 12)
    #expect(e.bubbleAge(at: 12) == 2 && e.flareAge(at: 12) == 2 && e.popAge(at: 12) == nil && e.sleigh != nil)
    e.step(to: 19.5)
    #expect(e.bubbleAge(at: 19.5) == nil && e.flareAge(at: 19.5) == nil && e.sleigh != nil)
    e.step(to: 21)
    #expect(e.sleigh == nil)
}
@Test func onlyTheNewYearsFireworksBringTheGreeting() {
    var e = SceneEvents(seed: 1, size: SIMD2(1512, 945))
    #expect(!e.showsNewYearGreeting)
    e.play(.fireworks(duration: 15), at: 0)
    var t = 0.0
    while t < 5 { t += 1.0 / 60; e.step(to: t) }
    #expect(e.fireworks != nil && !e.showsNewYearGreeting)  // started by hand: the sign keeps what the date says
    e.play(.fireworks(duration: 60), at: t)                  // already running: ignored
    while t < 17 { t += 1.0 / 60; e.step(to: t) }
    #expect(e.fireworks == nil)
    e.play(.fireworks(duration: 15, newYear: true), at: t)
    #expect(e.showsNewYearGreeting)
    while t < 35 { t += 1.0 / 60; e.step(to: t) }
    #expect(e.fireworks == nil && !e.showsNewYearGreeting)
    e.play(.fireworks(duration: 15), at: t)                  // the greeting went with the New Year's fireworks
    #expect(e.fireworks != nil && !e.showsNewYearGreeting)
}
@Test func theNewYearArrivingDuringFireworksStartedByHandBringsTheGreeting() {
    var e = SceneEvents(seed: 1, size: SIMD2(1512, 945))
    e.play(.fireworks(duration: 15), at: 0); e.step(to: 1)
    e.play(.fireworks(duration: 60, newYear: true), at: 1)
    #expect(e.fireworks != nil && e.showsNewYearGreeting)
}
@Test func twoSleighsDoNotFlyTheSamePath() {
    var e = SceneEvents(seed: 1, size: SIMD2(1512, 945))
    e.play(.sleigh, at: 0); e.step(to: 3)
    var first: [ShapeVertex] = [], second: [ShapeVertex] = [], silhouette: [ShapeVertex] = []
    e.sleigh!.append(layout: SceneLayout(size: e.size), time: 3, isDark: false, silhouette: &silhouette, sparks: &first)
    e.step(to: 20); e.play(.sleigh, at: 20); e.step(to: 23)
    e.sleigh!.append(layout: SceneLayout(size: e.size), time: 23, isDark: false, silhouette: &silhouette, sparks: &second)
    #expect(first != second)
}
