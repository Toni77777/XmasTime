import Foundation
import Testing
@testable import XmasTime

private func warsaw() -> Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Warsaw")!; return c }
private func at(_ text: String) -> Date {
    let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "Europe/Warsaw")
    f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"; return f.date(from: text)!
}
private final class FakeClock {
    var now: Date
    init(_ now: Date) { self.now = now }
}
private func idleTicks() -> RepeatingTask { RepeatingTask(pause: { try? await Task.sleep(for: .seconds(3600)) }) }

@Test func theScheduleFindsFullHoursSeenLive() {
    let table: [(Date, Date, Int?)] = [
        (at("2026-12-03T13:59:59"), at("2026-12-03T14:00:00"), 14),
        (at("2026-12-03T13:59:59") + 0.5, at("2026-12-03T14:00:00"), 14),
        (at("2026-12-03T14:00:00"), at("2026-12-03T14:00:01"), nil),
        (at("2026-12-03T13:59:58") + 0.5, at("2026-12-03T14:00:00") + 0.5, 14),
        (at("2026-12-03T13:59:58"), at("2026-12-03T14:00:01"), nil),
        (at("2026-12-31T23:59:59"), at("2027-01-01T00:00:00"), 0),
        (at("2026-12-03T14:00:01"), at("2026-12-03T14:00:00"), nil),
        (at("2026-12-03T14:10:00"), at("2026-12-03T14:10:01"), nil)
    ]
    table.forEach { previous, now, hour in #expect(MelodySchedule.fullHour(from: previous, to: now, calendar: warsaw()) == hour, "\(previous) \(now)") }
}

@Test func theMelodyOfTheHourPlaysOnTheHour() async {
    let out = FakeOutput(), clock = FakeClock(at("2026-12-03T13:59:59") + 0.5)
    let h = HourlyMelody(player: quickPlayer(out), calendar: warsaw(), now: { clock.now }, ticks: idleTicks())
    h.isActive = true
    clock.now += 0.7; h.check()
    await eventually { out.played.count == 1 }
    #expect(out.played == [countFor(.deckTheHalls)])                       // 14 % 4 == 2
}

@Test func theTicksPlayTheMelodyOnTheHour() async throws {
    let out = FakeOutput(), clock = FakeClock(at("2026-12-03T13:59:59") + 0.5)
    let h = HourlyMelody(player: quickPlayer(out), calendar: warsaw(), now: { clock.now }, ticks: RepeatingTask(pause: { await Task.yield() }))
    h.isActive = true
    clock.now += 0.7                                                        // only the ticks read it
    await eventually { out.played.count == 1 }
    try await Task.sleep(for: .milliseconds(50))
    h.isActive = false
    #expect(out.played == [countFor(.deckTheHalls)])
}

@Test func nothingPlaysWhileInactive() async throws {
    let out = FakeOutput(), clock = FakeClock(at("2026-12-03T13:59:59"))
    let h = HourlyMelody(player: quickPlayer(out), calendar: warsaw(), now: { clock.now }, ticks: idleTicks())
    h.check(); clock.now += 1; h.check()
    try await Task.sleep(for: .milliseconds(50))
    #expect(out.played.isEmpty)
}

@Test func aJumpAcrossTheHourPlaysNothing() async throws {
    let out = FakeOutput(), clock = FakeClock(at("2026-12-03T13:59:50"))
    let h = HourlyMelody(player: quickPlayer(out), calendar: warsaw(), now: { clock.now }, ticks: idleTicks())
    h.isActive = true
    clock.now += 40; h.check()                                              // the Mac slept across the hour
    try await Task.sleep(for: .milliseconds(50))
    #expect(out.played.isEmpty)
}

@Test func becomingActiveJustAfterTheHourPlaysNothing() async throws {
    let out = FakeOutput(), clock = FakeClock(at("2026-12-03T14:00:00") + 0.3)
    let h = HourlyMelody(player: quickPlayer(out), calendar: warsaw(), now: { clock.now }, ticks: idleTicks())
    h.isActive = true
    clock.now += 0.5; h.check()
    try await Task.sleep(for: .milliseconds(50))
    #expect(out.played.isEmpty)
}

@Test func settingActiveAgainWhileActiveKeepsThePreviousReading() async {
    let out = FakeOutput(), clock = FakeClock(at("2026-12-03T13:59:59") + 0.5)
    let h = HourlyMelody(player: quickPlayer(out), calendar: warsaw(), now: { clock.now }, ticks: idleTicks())
    h.isActive = true
    clock.now = at("2026-12-03T14:00:00") + 0.5
    h.isActive = true                                                       // a settings write just after the hour
    clock.now = at("2026-12-03T14:00:01") + 0.2; h.check()
    await eventually { out.played.count == 1 }
    #expect(out.played == [countFor(.deckTheHalls)])
}

@Test func goingInactiveSilencesThePhraseAndStopsTheTicks() async {
    let out = FakeOutput(), clock = FakeClock(at("2026-12-03T13:59:59")), ticks = idleTicks(), player = quickPlayer(out)
    let h = HourlyMelody(player: player, calendar: warsaw(), now: { clock.now }, ticks: ticks)
    h.isActive = true
    #expect(ticks.isRunning)
    clock.now += 1; h.check()
    await eventually { player.isPlaying }
    h.isActive = false
    #expect(!ticks.isRunning && !player.isPlaying && out.stops >= 1 && out.played == [countFor(.deckTheHalls)])
}
