import simd
import Testing
@testable import XmasTime

private let layout = SceneLayout(size: SIMD2(1512, 864))
private let u: Float = 864.0 / 690
private let drift = Drift(width: 1512, seed: 1)
private let meshes = ThemeMeshes(theme: .classic, unit: layout.unit)

@Test func theSignStandsLeftOfTheTree() {
    let c = Sign.boardCenter(layout: layout, drift: drift)
    #expect(abs(c.x - layout.signX) < 0.001 && abs(c.y - (864 + 5 * u - 74 * u)) < 0.001 && c.x + 57 * u < layout.treeX - 60 * u)
}
@Test func theSignIsAStakeAndABoard() {
    let c = Sign.boardCenter(layout: layout, drift: drift)
    let v = Sign.shapes(layout: layout, drift: drift, capAmount: 0, meshes: meshes)
    #expect(v[0].colorA == SIMD4<Float>.rgb(0x7A4F28))
    #expect(v.contains { $0.kind == 1 && $0.colorA == SIMD4<Float>.rgb(0xC9935A) && $0.colorB == SIMD4<Float>.rgb(0x9A6634) })
    let xs = v.map(\.position.x), ys = v.map(\.position.y)
    #expect(xs.min()! > c.x - 62 * u && xs.max()! < c.x + 62 * u && ys.min()! > c.y - 30 * u && ys.max()! < 864 + 7 * u)
    #expect(Sign.shapes(layout: layout, drift: drift, capAmount: 1, meshes: meshes).count > v.count)
}
@Test func theBoardIsTilted() {
    let c = Sign.boardCenter(layout: layout, drift: drift)
    let board = Sign.shapes(layout: layout, drift: drift, capAmount: 0, meshes: meshes).filter { $0.kind == 1 && $0.coverage == 1 }
    let left = board.filter { $0.position.x < c.x - 50 * u }.map(\.position.y).min()!
    let right = board.filter { $0.position.x > c.x + 50 * u }.map(\.position.y).min()!
    #expect(left > right + 2 * u)                                                           // turned anticlockwise on screen: the right end is higher
}
@Test func aSignWithoutRoomDrawsNothing() {
    #expect(Sign.shapes(layout: SceneLayout(size: SIMD2(0, 0)), drift: drift, capAmount: 1, meshes: ThemeMeshes(theme: .classic, unit: 0)).isEmpty)
}
@Test func appendingASignKeepsWhatIsThere() {
    let whole = Sign.shapes(layout: layout, drift: drift, capAmount: 0.5, meshes: meshes)
    var v = Array(whole.prefix(3))
    Sign.append(layout: layout, drift: drift, capAmount: 0.5, meshes: meshes, into: &v)
    #expect(v == Array(whole.prefix(3)) + whole)
}

@Test func theSignCarriesItsMessage() {
    let center = Sign.boardCenter(layout: layout, drift: drift)
    let label = Sign.label(SignMessage(title: "23 days", subtitle: "until Christmas"), center: center, layout: layout, look: meshes.signLook)
    #expect(simd_distance(label.center, center) < 0.001 && label.angle == ClassicTheme.sign.tilt && label.opacity == 1)
    #expect(label.content.lines[0].style.color == SIMD4<Float>.rgb(0xFFF6E6) && label.content.shadow?.color == SIMD4<Float>.rgb(0x46280A, alpha: 0.6))
    #expect(abs(label.content.size.x - 108 * u) < 0.01 && abs(label.content.size.y - 44 * u) < 0.01 && label.content.shadow != nil)
    #expect(label.content.lines.map(\.text) == ["23 days", "until Christmas"])
    #expect(abs(label.content.lines[0].style.size - 21 * u) < 0.001 && abs(label.content.lines[0].centerY - 15 * u) < 0.001)
    #expect(abs(label.content.lines[1].style.size - 10.5 * u) < 0.001 && abs(label.content.lines[1].centerY - 34 * u) < 0.001)
    let greeting = Sign.label(SignMessage(title: "Merry Christmas!", subtitle: nil), center: center, layout: layout, look: meshes.signLook)
    #expect(greeting.content.lines.count == 1 && abs(greeting.content.lines[0].style.size - 11.5 * u) < 0.001 && abs(greeting.content.lines[0].centerY - 22 * u) < 0.001)
}
@Test func aGreetingWithALineBreakTakesTwoLines() {
    let two = Sign.label(SignMessage(title: "Szczęśliwego\nNowego Roku!", subtitle: nil), center: SIMD2(700, 600), layout: layout, look: meshes.signLook)
    let middles = two.content.lines.map(\.centerY)
    #expect(two.content.lines.map(\.text) == ["Szczęśliwego", "Nowego Roku!"] && middles.count == 2 && zip(middles, [14.5 * u, 29.5 * u]).allSatisfy { abs($0 - $1) < 0.001 })
    #expect(two.content.lines.allSatisfy { abs($0.style.size - 11.5 * u) < 0.001 && $0.style.weight == 0.4 })
    let one = Sign.label(SignMessage(title: "Merry Christmas!", subtitle: nil), center: SIMD2(700, 600), layout: layout, look: meshes.signLook)
    #expect(one.content.lines.count == 1 && one.content.lines.allSatisfy { abs($0.centerY - 22 * u) < 0.001 })
}
