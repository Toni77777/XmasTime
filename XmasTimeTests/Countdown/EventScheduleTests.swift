import Foundation
import Testing
@testable import XmasTime

private func calendar() -> Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Warsaw")!; return c }
private func date(_ text: String) -> Date {
    let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "Europe/Warsaw")
    f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"; return f.date(from: text)!
}
/// Half a second after each of the two times.
private func events(at a: String, _ b: String) -> [ScheduledEvent] {
    EventSchedule.events(from: date(a) + 0.5, to: date(b) + 0.5, calendar: calendar())
}

@Test func newYearMidnightBringsFireworksWithoutTheSleigh() {
    #expect(events(at: "2026-12-31T23:59:59", "2027-01-01T00:00:00") == [.newDay, .fireworks])
    var persian = Calendar(identifier: .persian); persian.timeZone = TimeZone(identifier: "Europe/Warsaw")!
    #expect(EventSchedule.events(from: date("2026-12-31T23:59:59") + 0.5, to: date("2027-01-01T00:00:00") + 0.5, calendar: persian) == [.newDay, .fireworks])
}
@Test func christmasMidnightFlaresTheStar() {
    #expect(events(at: "2026-12-24T23:59:59", "2026-12-25T00:00:00") == [.newDay, .starFlare, .sleigh])
    #expect(events(at: "2027-01-06T23:59:59", "2027-01-07T00:00:00") == [.newDay, .sleigh])
}
@Test func theSleighComesEveryHour() {
    #expect(events(at: "2026-12-03T14:59:59", "2026-12-03T15:00:00") == [.sleigh])
    #expect(events(at: "2026-12-03T15:00:00", "2026-12-03T15:00:01").isEmpty)
    #expect(EventSchedule.events(from: date("2026-12-03T14:59:59"), to: date("2026-12-03T15:00:00"), calendar: calendar()) == [.sleigh])
    #expect(EventSchedule.events(from: date("2026-12-03T15:00:00"), to: date("2026-12-03T15:00:01"), calendar: calendar()).isEmpty)
}
@Test func longGapsFireNothing() {
    #expect(EventSchedule.events(from: date("2026-12-31T23:59:00"), to: date("2027-01-01T00:00:30"), calendar: calendar()).isEmpty)
    #expect(EventSchedule.events(from: date("2027-01-01T00:00:01"), to: date("2026-12-31T23:59:59"), calendar: calendar()).isEmpty)
    #expect(EventSchedule.events(from: date("2026-12-31T23:59:59"), to: date("2027-01-01T00:00:01"), calendar: calendar()) == [.newDay, .fireworks])
}
@Test func fakeDateMovesTheClock() {
    let name = "EventScheduleTests.fakeDate"; let d = UserDefaults(suiteName: name)!; d.removePersistentDomain(forName: name)
    let now = date("2026-12-03T10:00:00"), zone = TimeZone(identifier: "Europe/Warsaw")!
    #expect(WallClock(defaults: d, now: now, timeZone: zone).offset == 0 && WallClock().date(at: now) == now)
    d.set("2026-12-24T23:59:50", forKey: WallClock.fakeDateKey)
    let clock = WallClock(defaults: d, now: now, timeZone: zone)
    #expect(clock.date(at: now) == date("2026-12-24T23:59:50") && clock.date(at: now + 15) == date("2026-12-25T00:00:05"))
    d.set("tomorrow", forKey: WallClock.fakeDateKey)
    #expect(WallClock(defaults: d, now: now, timeZone: zone).offset == 0)
    d.removePersistentDomain(forName: name)
}
