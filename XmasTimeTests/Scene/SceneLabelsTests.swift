import simd
import Testing
@testable import XmasTime

private let layout = SceneLayout(size: SIMD2(1512, 945))
private let center = SIMD2<Float>(1200, 700)
private let look = ThemeMeshes(theme: .classic, unit: layout.unit).signLook
private func signText(_ labels: inout SceneLabels, _ phase: CountdownPhase = .days(23), greeting: Bool = false,
                      boardCenter: SIMD2<Float>? = center, build: Int = 1) -> TextLabel? {
    labels.sign(phase: phase, holiday: .christmas, greeting: greeting, boardCenter: boardCenter, boardBuild: build, layout: layout, look: look)
}

@Test func theSignTextIsBuiltOncePerWordsAndBoard() throws {
    var labels = SceneLabels()
    let first = try #require(signText(&labels)), second = try #require(signText(&labels))
    #expect(first == second && first.content.lines.map(\.text) == ["23 days", "until Christmas"] && labels.signBuilds == 1)
    _ = signText(&labels, .days(22)); #expect(labels.signBuilds == 2)
    let greeting = try #require(signText(&labels, .days(22), greeting: true))
    #expect(labels.signBuilds == 3 && greeting.content.lines.map(\.text) == ["Happy New Year!"])
    _ = signText(&labels, .days(22), greeting: true, build: 2); #expect(labels.signBuilds == 4)
}
@Test func withoutABoardThereIsNoSignText() {
    var labels = SceneLabels()
    #expect(signText(&labels, boardCenter: nil) == nil && labels.signBuilds == 0)
}
@Test func theBubbleTextFollowsTheHeadAndFades() {
    var labels = SceneLabels()
    let near = SIMD2<Float>(1300, 800), far = SIMD2<Float>(1310, 780)
    let first = labels.bubble(layout: layout, head: near, opacity: 0.4)
    let second = labels.bubble(layout: layout, head: far, opacity: 0.9)
    #expect(first.content == second.content)
    #expect(first.center == Bubble.center(layout: layout, head: near) && first.opacity == 0.4)
    #expect(second.center == Bubble.center(layout: layout, head: far) && second.opacity == 0.9)
}
@Test func anotherSceneUnitRebuildsTheBubbleText() {
    var labels = SceneLabels()
    let head = SIMD2<Float>(1300, 800)
    let first = labels.bubble(layout: layout, head: head, opacity: 1)
    let second = labels.bubble(layout: SceneLayout(size: SIMD2(1512, 700)), head: head, opacity: 1)
    #expect(first.content != second.content && first.content.lines.map(\.text) == second.content.lines.map(\.text))
}
@Test func resetKeepsTheBuildCount() {
    var labels = SceneLabels()
    _ = signText(&labels)
    labels.reset()
    _ = signText(&labels)
    #expect(labels.signBuilds == 2)
}
