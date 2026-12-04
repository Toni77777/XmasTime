import Foundation
import Testing
@testable import XmasTime

private func idleTicks() -> RepeatingTask { RepeatingTask(pause: { try? await Task.sleep(for: .seconds(3600)) }) }
private func localTime() -> LocalTime { LocalTime(wallClock: WallClock(offset: 0), calendar: Calendar(identifier: .gregorian)) }
private func controller(_ out: FakeOutput, _ time: LocalTime = localTime()) -> MelodyController {
    MelodyController(player: quickPlayer(out), localTime: time, ticks: idleTicks())
}

/// `#expect` cannot call a mutating member, so the gate is updated here.
private func gateSilences(_ gate: inout MelodyGate, shown: Bool, switchedOn: Bool) -> Bool {
    gate.update(shown: shown, switchedOn: switchedOn)
}

@Test func theGateSilencesOnlyOnAFallingEdge() {
    var gate = MelodyGate()
    #expect(!gateSilences(&gate, shown: false, switchedOn: false))
    #expect(!gateSilences(&gate, shown: true, switchedOn: true))
    #expect(gateSilences(&gate, shown: false, switchedOn: true))      // the snow stopped being shown
    #expect(!gateSilences(&gate, shown: false, switchedOn: true))     // still hidden: a preview survives
    #expect(!gateSilences(&gate, shown: true, switchedOn: true))
    #expect(gateSilences(&gate, shown: true, switchedOn: false))      // the switch was turned off
    #expect(gateSilences(&gate, shown: false, switchedOn: false))     // and then the snow stopped being shown
    #expect(!gateSilences(&gate, shown: false, switchedOn: false))
    #expect(!gateSilences(&gate, shown: true, switchedOn: false))
}

@Test func applyRunsTheHourlyMelodyOnlyWhileSwitchedOnAndShown() {
    let melodies = controller(FakeOutput())
    melodies.apply(volume: 0.3, switchedOn: true, snowShown: true)
    #expect(melodies.hourly.isActive && melodies.player.volume == 0.3)
    melodies.apply(volume: 0.3, switchedOn: true, snowShown: false)
    #expect(!melodies.hourly.isActive)
    melodies.apply(volume: 0.3, switchedOn: true, snowShown: true)
    melodies.apply(volume: 0.3, switchedOn: false, snowShown: true)
    #expect(!melodies.hourly.isActive)
}

@Test func aPreviewSurvivesUntilTheSnowStopsBeingShown() async {
    let melodies = controller(FakeOutput())
    melodies.apply(volume: 0.5, switchedOn: false, snowShown: false)
    melodies.playNext()
    await eventually { melodies.player.isPlaying }
    melodies.apply(volume: 0.5, switchedOn: false, snowShown: false)
    #expect(melodies.player.isPlaying)
    melodies.apply(volume: 0.5, switchedOn: false, snowShown: true)
    melodies.apply(volume: 0.5, switchedOn: false, snowShown: false)
    await eventually { !melodies.player.isPlaying }
    #expect(!melodies.player.isPlaying)
}

@Test func playNextGoesOnInTurn() async {
    let out = FakeOutput()
    let time = LocalTime(wallClock: WallClock(offset: 3600), calendar: Calendar(identifier: .gregorian))
    let melodies = controller(out, time)
    let first = MelodyID.forHour(time.calendar.component(.hour, from: time.now) + 1)
    melodies.playNext(); await eventually { out.played.count == 1 }
    melodies.playNext(); await eventually { out.played.count == 2 }
    #expect(out.played == [countFor(first), countFor(first.next)])
}
