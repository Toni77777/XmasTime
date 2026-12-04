import CoreGraphics
import Foundation
import simd
import Testing
@testable import XmasTime

private let layout = SceneLayout(size: SIMD2(1512, 864))

@Test func layoutPlacesTheCharactersOnTheRight() {
    let u: Float = 864.0 / 690
    #expect(abs(layout.unit - u) < 0.0001 && layout.fitsCharacters)
    #expect(abs(layout.treeX - (1512 - 215 * u)) < 0.01 && abs(layout.snowmanX - (1512 - 92 * u)) < 0.01 && abs(layout.signX - (1512 - 335 * u)) < 0.01)
    #expect(layout.signX < layout.treeX && layout.treeX < layout.snowmanX && layout.snowmanX + 40 * u < 1512)
}
@Test func groundFollowsTheDrift() {
    var drift = Drift(width: 1512, seed: 1)
    (0..<40).forEach { _ in drift.deposit(at: 800) }
    #expect(layout.ground(at: 100, drift: drift) == 864 && layout.ground(at: 800, drift: drift) < 864 - 9)
}
@Test func theLeftCornerMirrorsTheGround() {
    var drift = Drift(width: 1512, seed: 1); drift.setBase { x in x < 400 ? 50 : 0 }
    let left = SceneLayout(size: SIMD2(1512, 945), corner: .left), right = SceneLayout(size: SIMD2(1512, 945))
    #expect(left.ground(at: 1412, drift: drift) == 895 && right.ground(at: 1412, drift: drift) == 945)
    #expect(left.mirroredX(100) == 1412 && right.mirroredX(100) == 100 && left.mirrored(SIMD2(100, 7)) == SIMD2(1412, 7) && left.mirrored(nil) == nil)
    #expect(left != right)
}
@Test func narrowScreensGetNoCharacters() {
    #expect(SceneLayout(size: SIMD2(500, 864)).fitsCharacters == false)        // needs 480 * 1.252 = 601
    #expect(SceneLayout(size: SIMD2(1080, 1920)).fitsCharacters == false)      // portrait: needs 1336
    #expect(SceneLayout(size: SIMD2(700, 864)).fitsCharacters)
}
@Test func degenerateLayoutIsSafe() {
    [SIMD2<Float>.zero, SIMD2(.nan, 800), SIMD2(1500, -4), SIMD2(.infinity, .infinity)].forEach { bad in
        let l = SceneLayout(size: bad)
        #expect(l.fitsCharacters == false && l.unit.isFinite && l.treeX.isFinite)
    }
}
@Test func palettes() {
    #expect(LightPalette.multi.colors.count == 5 && LightPalette.warm.colors.count == 1 && LightPalette.candy.colors.count == 2)
    #expect(LightSettings().color(index: 7) == SIMD3<Float>(70, 215, 125) / 255)
    #expect(LightSettings(palette: .warm).color(index: 3) == SIMD3<Float>(255, 214, 150) / 255)
}
@Test func patternValues() {
    #expect(abs(LightSettings(pattern: .steady).brightness(index: 0, time: 0) - 0.92) < 0.0001)
    #expect(abs(LightSettings(pattern: .wave).brightness(index: 0, time: 0) - 0.6) < 0.0001)
    let chase = LightSettings(pattern: .chase)
    #expect(chase.brightness(index: 0, time: 0) == 1 && chase.brightness(index: 1, time: 0) == 0.5)
    #expect(chase.brightness(index: 2, time: 0) == 0.14 && chase.brightness(index: 5, time: 0) == 1)
    #expect(chase.brightness(index: 0, time: 1.0 / 7) == 0.14 && chase.brightness(index: 1, time: 1.0 / 7) == 1)
}
@Test func everyPatternStaysInRangeAndMoves() {
    LightPattern.allCases.forEach { pattern in
        let values = (0..<2000).map { LightSettings(pattern: pattern).brightness(index: $0 % 45, time: Double($0) * 0.037) }
        #expect(values.allSatisfy { $0 >= 0.1 && $0 <= 1 })
        if pattern != .steady { #expect(values.max()! - values.min()! > 0.4) }
    }
}
@Test func patternsWorkAtLargeTimes() {
    let t = 1.0e7
    [LightPattern.twinkle, .wave, .chase].forEach { pattern in
        let now = (0..<45).map { LightSettings(pattern: pattern).brightness(index: $0, time: t) }
        let later = (0..<45).map { LightSettings(pattern: pattern).brightness(index: $0, time: t + 0.4) }
        #expect(now != later && now.allSatisfy(\.isFinite))
    }
}
@Test func springsSettleOnTheirTargets() {
    var state = SceneState(seed: 1)
    #expect(state.look == SceneState.restingLook && state.lifts.isEmpty && state.capAmount == 0)
    (0..<600).forEach { step in
        state.advance(dt: 1.0 / 60, time: Double(step) / 60, intensity: 0.37, liftTargets: [0, 1, 0.5], lookTarget: SIMD2(5, -3.4))
    }
    #expect(abs(state.lifts[1] - 1) < 0.001 && abs(state.lifts[2] - 0.5) < 0.001 && state.lifts[0] == 0)
    #expect(simd_distance(state.look, SIMD2(5, -3.4)) < 0.001)
    let settled = state
    state.advance(dt: 1.0 / 60, time: 10.02, intensity: 0.37, liftTargets: [0, 1, 0.5], lookTarget: SIMD2(5, -3.4))
    #expect(simd_distance(state.look, settled.look) < 0.0001 && abs(state.lifts[1] - settled.lifts[1]) < 0.0001)
    (0..<600).forEach { step in state.advance(dt: 1.0 / 60, time: 11 + Double(step) / 60, intensity: 0.37, liftTargets: [], lookTarget: nil) }
    #expect(state.lifts.isEmpty && simd_distance(state.look, SceneState.restingLook) < 0.001)
}
@Test func capsGrowWithSnowAndMeltWhenOff() {
    var state = SceneState(seed: 1)
    state.advance(dt: 300, time: 300, intensity: 0.37, liftTargets: [], lookTarget: nil)
    #expect(abs(state.capAmount - 300 * (0.0006 + 0.0028 * 0.37)) < 0.0001)
    state.advance(dt: 5000, time: 5300, intensity: 1, liftTargets: [], lookTarget: nil)
    #expect(state.capAmount == 1)
    state.settle(seconds: 500); #expect(abs(state.capAmount - 0.6) < 0.0001)
    state.settle(seconds: 1_000_000); #expect(state.capAmount == 0)
    state.advance(dt: -1, time: 0, intensity: 1, liftTargets: [], lookTarget: nil); #expect(state.capAmount == 0)
}
@Test func settlingReturnsTheSceneToRest() {
    var state = SceneState(seed: 1)
    (0..<60).forEach { step in
        state.advance(dt: 1.0 / 60, time: Double(step) / 60, intensity: 0.37, liftTargets: [1, 1, 1], lookTarget: SIMD2(5, 3))
    }
    let before = state.capAmount
    state.settle(seconds: 10)
    #expect(state.lifts.allSatisfy { $0 == 0 } && state.look == SceneState.restingLook && state.capAmount < before)
}
@Test func theSnowmanWavesNowAndThen() {
    var state = SceneState(seed: 4)
    #expect(state.nextWave >= 30 && state.nextWave <= 60 && state.isWaving(at: 0) == false)
    let first = state.nextWave
    state.advance(dt: 1.0 / 60, time: first, intensity: 0, liftTargets: [], lookTarget: nil)
    #expect(state.isWaving(at: first + 1) && state.isWaving(at: first + 2.3) == false)
    state.advance(dt: 1.0 / 60, time: first + 2.3, intensity: 0, liftTargets: [], lookTarget: nil)
    #expect(state.waveStart == nil && state.nextWave >= first + 2.3 + 30 && state.nextWave <= first + 2.3 + 60)
    #expect(SceneState(seed: 4).nextWave == first && SceneState(seed: 5).nextWave != first)
}
@Test func theWaveLastsAWholeNumberOfHalfSwings() {
    #expect(abs(sin(9 * SceneState.waveDuration)) < 1e-9)
}
@Test func wavesKeepComingAfterLongUptime() {
    var state = SceneState(seed: 4, time: 1.0e7)
    #expect(state.nextWave >= 1.0e7 + 30 && state.nextWave <= 1.0e7 + 60)
    state.advance(dt: 1.0 / 60, time: state.nextWave, intensity: 0, liftTargets: [], lookTarget: nil)
    #expect(state.waveStart != nil)
}
@Test func lookTargetPointsAtTheCursor() {
    let head = SIMD2<Float>(1000, 600), u: Float = 1.25
    #expect(SceneState.lookTarget(cursor: nil, head: head, unit: u) == nil)
    #expect(SceneState.lookTarget(cursor: head, head: head, unit: u) == .zero)
    #expect(SceneState.lookTarget(cursor: SIMD2(0, 600), head: head, unit: u) == SIMD2(-5, 0))            // far left: full turn
    let near = SceneState.lookTarget(cursor: SIMD2(1000, 600 - 110 * u), head: head, unit: u)!
    #expect(abs(near.x) < 0.0001 && abs(near.y + 1.7) < 0.0001)                                           // half the distance, straight up
}
@Test func snowLump() {
    #expect(SnowCap.lump(x: 0, y: 10, width: 20, height: 0.3) == nil)
    let box = SnowCap.lump(x: 0, y: 10, width: 20, height: 5)!.boundingBoxOfPath
    #expect(box.maxY <= 10.001 && box.minY < 5 && box.minX > -4 && box.maxX < 24)
}

@Test func aBoostLightsEveryBulbFully() {
    LightPattern.allCases.forEach { pattern in
        let plain = LightSettings(pattern: pattern)
        var full = plain; full.boost = 1
        var half = plain; half.boost = 0.5
        #expect((0..<40).allSatisfy { full.brightness(index: $0, time: 3.7) == 1 })
        #expect((0..<40).allSatisfy { abs(half.brightness(index: $0, time: 3.7) - (plain.brightness(index: $0, time: 3.7) * 0.5 + 0.5)) < 0.0001 })
    }
}
@Test func theFiguresSpanFromTheSignToTheSnowman() {
    let layout = SceneLayout(size: SIMD2(1512, 945))
    #expect(layout.figuresLeft == layout.signX - 75 * layout.unit && layout.figuresRight == layout.snowmanX + 48 * layout.unit)
}
