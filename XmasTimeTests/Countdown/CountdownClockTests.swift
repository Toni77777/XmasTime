import Foundation
import Testing
@testable import XmasTime

private func warsaw() -> Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Warsaw")!; return c }
private func at(_ text: String) -> Date {
    let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "Europe/Warsaw")
    f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"; return f.date(from: text)!
}
private func christmasClock() -> CountdownClock { CountdownClock(holiday: .christmas, calendar: warsaw()) }

@Test func theFirstReadingCountsDownAndReportsNothing() {
    var c = christmasClock()
    #expect(c.countdown == nil)
    #expect(c.read(at("2026-12-02T12:00:00")) == .init())
    #expect(c.countdown?.phase == .days(23))
}
@Test func readingsInOneSecondReportNothing() {
    var c = christmasClock()
    #expect(c.read(at("2026-12-03T13:59:59")) == .init())
    #expect(c.read(at("2026-12-03T13:59:59") + 0.9) == .init())
}
@Test func theHourBringsTheSleigh() {
    var c = christmasClock()
    _ = c.read(at("2026-12-03T13:59:59"))
    let reading = c.read(at("2026-12-03T14:00:00") + 0.2)
    #expect(reading.events == [.sleigh] && reading.addsOrnament == false)
}
@Test func newYearMidnightBringsTheNewDayAndTheFireworks() {
    var c = christmasClock()
    _ = c.read(at("2026-12-31T23:59:59"))
    let reading = c.read(at("2027-01-01T00:00:00") + 0.5)
    #expect(reading.events == [.newDay, .fireworks] && reading.addsOrnament == false)
}
@Test func anAdventMidnightAddsAnOrnament() {
    var c = christmasClock()
    _ = c.read(at("2026-12-02T23:59:59"))
    let reading = c.read(at("2026-12-03T00:00:00") + 0.2)
    #expect(reading.events == [.newDay, .sleigh] && reading.addsOrnament && c.countdown?.ornaments == 3)
    var after = christmasClock()
    _ = after.read(at("2026-12-26T23:59:59"))
    let decorated = after.read(at("2026-12-27T00:00:00") + 0.2)
    #expect(decorated.events == [.newDay, .sleigh] && decorated.addsOrnament == false)       // the tree stays full after Christmas
}
@Test func theMidnightBeforeJanuaryThirdCountsToTheNextChristmas() {
    var c = christmasClock()
    _ = c.read(at("2027-01-02T23:59:59"))
    #expect(c.countdown?.phase == .days(357))
    let reading = c.read(at("2027-01-03T00:00:00") + 0.2)
    #expect(reading.events == [.newDay, .sleigh] && !reading.addsOrnament && c.countdown?.phase == .days(356))
}
@Test func aJumpReportsNothingButKeepsCounting() {
    var c = christmasClock()
    _ = c.read(at("2026-12-31T23:59:00"))
    let reading = c.read(at("2027-01-01T00:05:00"))
    #expect(reading.events.isEmpty && !reading.addsOrnament)
    #expect(c.countdown == Countdown(now: at("2027-01-01T00:05:00"), holiday: .christmas, calendar: warsaw()))
}
@Test func aShortStallStillFindsTheHour() {
    var c = christmasClock()
    _ = c.read(at("2026-12-03T13:59:58"))
    _ = c.read(at("2026-12-03T13:59:58") + 0.9)                                     // the same second
    #expect(c.read(at("2026-12-03T13:59:58") + 2.4).events == [.sleigh])            // 1.5 s later, past 14:00
}
@Test func resetForgetsTheLastReading() {
    var c = christmasClock()
    _ = c.read(at("2026-12-03T13:59:59"))
    c.reset()
    #expect(c.countdown == nil)
    #expect(c.read(at("2026-12-03T14:00:00") + 0.2).events.isEmpty)
}

@Test func aNewHolidayRecountsAtTheNextReading() {
    var clock = christmasClock()
    _ = clock.read(at("2026-12-02T12:00:00"))
    clock.holiday = .newYear
    _ = clock.read(at("2026-12-02T12:00:00") + 0.1)                   // the same wall-clock second
    #expect(clock.countdown?.daysLeft == 30)
}
