import AVFAudio
import Foundation
import Synchronization
import Testing
@testable import XmasTime

@Test func aMelodyPlaysAtTheSquareOfTheVolume() async {
    let out = FakeOutput(), p = quickPlayer(out)
    p.volume = 0.5; p.play(.deckTheHalls)
    await eventually { p.isPlaying }
    #expect(out.played == [countFor(.deckTheHalls)] && out.gains == [0.25])
}
@Test func aSecondMelodyStopsTheFirst() async {
    let out = FakeOutput(), p = quickPlayer(out)
    p.play(.jingleBells); await eventually { out.played.count == 1 }
    p.play(.silentNight); await eventually { out.played.count == 2 }
    #expect(out.mostSounding == 1 && out.stops >= 1 && out.played.last == countFor(.silentNight))
}
@Test func onlyTheLastOfTwoPlaysWhileRenderingSounds() async throws {
    let out = FakeOutput(), held = HeldRender(), p = MelodyPlayer(output: out, render: held.render)
    p.play(.jingleBells); p.play(.silentNight)
    await eventually { held.waiting == 2 }
    held.release(); held.release()
    await eventually { out.played.count == 1 }
    try await Task.sleep(for: .milliseconds(50))
    #expect(out.played == [countFor(.silentNight)])
}
@Test func aStopWhileRenderingPlaysNothing() async throws {
    let out = FakeOutput(), held = HeldRender(), p = MelodyPlayer(output: out, render: held.render)
    p.play(.jingleBells); await eventually { held.waiting == 1 }
    #expect(held.waiting == 1)
    p.stop(); held.release()
    try await Task.sleep(for: .milliseconds(50))
    #expect(out.played.isEmpty && !p.isPlaying)
}
@Test func theVolumeChangesWhilePlaying() async {
    let out = FakeOutput(), p = quickPlayer(out)
    p.play(.deckTheHalls); await eventually { p.isPlaying }
    p.volume = 1
    #expect(out.gains.last == 1)
}
@Test func aRefusedOutputLeavesThePlayerQuietAndReady() async {
    let out = FakeOutput(); out.refuses = true
    let p = quickPlayer(out)
    p.play(.jingleBells)
    await eventually { out.refusals == 1 }
    #expect(!p.isPlaying && out.played.isEmpty && out.refusals == 1)
    out.refuses = false; p.play(.jingleBells)
    await eventually { p.isPlaying }
    #expect(out.played.count == 1)
}
@Test func atVolumeZeroAPlayWakesNoOutput() async throws {
    let out = FakeOutput(), p = quickPlayer(out)
    p.volume = 0; p.play(.jingleBells)
    try await Task.sleep(for: .milliseconds(50))
    #expect(out.played.isEmpty && out.gains.isEmpty && out.stops == 0 && !p.isPlaying)
    p.volume = 0.5; p.play(.jingleBells)
    await eventually { p.isPlaying }
    #expect(out.played == [countFor(.jingleBells)])
}
@Test func aStopDuringAStartLeavesNothingSounding() async throws {
    let out = FakeOutput(); out.holdsStarts = true
    let p = quickPlayer(out)
    p.play(.jingleBells); await eventually { out.startsWaiting == 1 }
    #expect(out.startsWaiting == 1)
    p.stop(); out.openStart()
    await eventually { out.played.count == 1 }
    try await Task.sleep(for: .milliseconds(50))
    #expect(out.played == [countFor(.jingleBells)] && out.mostSounding == 0 && !p.isPlaying)
}
@Test func aSecondPlayDuringAStartSoundsAlone() async throws {
    let out = FakeOutput(); out.holdsStarts = true
    let p = quickPlayer(out)
    p.play(.jingleBells); await eventually { out.startsWaiting == 1 }
    p.play(.silentNight); await eventually { out.startsWaiting == 2 }
    #expect(out.startsWaiting == 2)
    out.openStart(); await eventually { out.played.count == 1 }             // two starts opened together may resume in either order
    out.openStart(); await eventually { p.isPlaying }
    try await Task.sleep(for: .milliseconds(50))
    #expect(out.mostSounding == 1 && out.played == [countFor(.jingleBells), countFor(.silentNight)] && p.isPlaying)
}
@Test func aFinishedPhraseEndsPlaying() async {
    let out = FakeOutput(), p = quickPlayer(out)
    p.play(.jingleBells); await eventually { p.isPlaying }
    #expect(p.isPlaying && out.played.count == 1)
    out.finish()
    #expect(!p.isPlaying)
}
@Test func theEngineOutputPlaysOrRefusesWithoutCrashing() async {
    let out = EngineOutput()
    var finished = false
    let started = await out.play([Float](repeating: 0, count: 2_205), gain: 0) { finished = true }
    if started { await eventually(tries: 500) { finished } }                // up to 5 s: a waking or Bluetooth device lags
    #expect(!started || (finished && !out.isEngineRunning))
}
@Test func stoppingAnEngineOutputBeforeAnyPlayMakesNoEngine() {
    let out = EngineOutput()
    out.stop()
    #expect(!out.hasEngine && !out.isEngineRunning)
}
@Test func theAudioQueueRunsNoHigherThanThePlayerNodesCallbacks() {
    let ceiling = DispatchQoS.QoSClass.default.rawValue.rawValue            // the node's stop waits for that thread
    #expect(EngineOutput().queueQoS.qosClass.rawValue.rawValue <= ceiling)
}
@Test func aDeviceChangeLetsGoOfTheEngineItConcernsFromTheStart() async throws {
    let center = NotificationCenter(), parts = EngineParts(), out = EngineOutput(center: center, parts: parts)
    let engine = NSObject()
    parts.engineIdentity.withLock { $0 = ObjectIdentifier(engine) }         // published as a start makes it, before any play returns
    center.post(name: .AVAudioEngineConfigurationChange, object: NSObject())
    try await Task.sleep(for: .milliseconds(50))
    #expect(parts.phrase == 0 && parts.engineIdentity.withLock { $0 } == ObjectIdentifier(engine))
    center.post(name: .AVAudioEngineConfigurationChange, object: engine)
    await eventually { parts.engineIdentity.withLock { $0 } == nil }
    #expect(parts.phrase == 1 && parts.engineIdentity.withLock { $0 } == nil && !out.hasEngine)
}
