import Foundation
import Testing
@testable import XmasTime

private func calendar(_ zone: String = "Europe/Warsaw") -> Calendar {
    var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: zone)!; return c
}
private func date(_ text: String, _ zone: String = "Europe/Warsaw") -> Date {
    let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: zone)
    f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"; return f.date(from: text)!
}
private func countdown(_ text: String, _ holiday: Holiday = .christmas) -> Countdown {
    Countdown(now: date(text), holiday: holiday, calendar: calendar())
}

@Test func holidaysAndTheirDates() {
    #expect(Holiday.allCases.map { [$0.month, $0.day] } == [[12, 25], [1, 1]])
}
@Test func holidayDatesAreWrittenByTheSystem() {
    #expect(Holiday.christmas.dayText(locale: Locale(identifier: "en_US")) == "December 25")
    #expect(Holiday.newYear.dayText(locale: Locale(identifier: "ru")) == "1 января")
    #expect(Holiday.newYear.dayText(locale: Locale(identifier: "pl")) == "1 stycznia")
    #expect(Holiday.christmas.dayText(locale: Locale(identifier: "de")) == "25. Dezember")
    #expect(Holiday.christmas.title(locale: Locale(identifier: "en_US")) == "Christmas (December 25)")
    #expect(Holiday.newYear.title(locale: Locale(identifier: "en_GB")) == "New Year (1 January)")
}
@Test func theDateLocaleFollowsTheAppLanguage() {
    #expect(DisplayLocale.matching(localization: "ru", current: Locale(identifier: "uk_UA")).identifier == "ru")
    #expect(DisplayLocale.matching(localization: "en", current: Locale(identifier: "en_GB")).identifier == "en_GB")
    #expect(DisplayLocale.matching(localization: "pt-PT", current: Locale(identifier: "pt_BR")).identifier == "pt_BR")
    #expect(DisplayLocale.matching(localization: "en", current: Locale(identifier: "ja_JP")).identifier == "en")
}
@Test func daysCountCalendarDates() {
    let c = countdown("2026-12-01T12:00:00")
    #expect(c.daysLeft == 24 && c.phase == .days(24) && c.ornaments == 1 && c.gifts == 0)
    #expect(countdown("2026-12-01T00:00:00").daysLeft == 24 && countdown("2026-12-01T23:59:59").daysLeft == 24)
}
@Test func giftsAppearSevenFourAndOneDayBefore() {
    #expect([("2026-12-17T12:00:00", 0), ("2026-12-18T00:00:00", 1), ("2026-12-20T12:00:00", 1),
             ("2026-12-21T00:00:00", 2), ("2026-12-24T00:00:00", 3)].allSatisfy { countdown($0.0).gifts == $0.1 })
    #expect(countdown("2026-12-18T00:00:00").ornaments == 18 && countdown("2026-12-21T00:00:00").ornaments == 21)
}
@Test func theLastDayCountsSeconds() {
    #expect(countdown("2026-12-24T23:59:30").phase == .lastDay(secondsLeft: 30))
    #expect(countdown("2026-12-24T00:00:00").phase == .lastDay(secondsLeft: 86_400))
    #expect(countdown("2026-12-24T12:00:00").ornaments == 24 && countdown("2026-12-24T12:00:00").starIsBright)
    #expect(!countdown("2026-12-23T12:00:00").starIsBright)
}
@Test func theHolidayLastsAllDay() {
    ["2026-12-25T00:00:00", "2026-12-25T23:59:59"].forEach { t in
        let c = countdown(t)
        #expect(c.phase == .holiday && c.daysLeft == 0 && c.ornaments == 24 && c.gifts == 3 && c.starIsBright)
    }
}
@Test func theTreeStaysDecoratedForTwoWeeks() {
    let after = countdown("2026-12-26T09:00:00")
    #expect(after.phase == .days(364) && after.daysSince == 1 && after.ornaments == 24 && after.gifts == 3 && !after.starIsBright)
    #expect(countdown("2027-01-08T23:00:00").ornaments == 24 && countdown("2027-01-08T23:00:00").daysSince == 14)
    let later = countdown("2027-01-09T00:00:00")
    #expect(later.ornaments == 0 && later.gifts == 0 && later.phase == .days(350))
}
@Test func adventRunsFromTheFirstOrnamentToTheEve() {
    #expect(countdown("2026-12-03T12:00:00").isAdvent && countdown("2026-12-24T12:00:00").isAdvent && !countdown("2026-12-25T12:00:00").isAdvent && !countdown("2026-12-27T12:00:00").isAdvent && !countdown("2026-11-30T12:00:00").isAdvent)
}
@Test func otherHolidays() {
    #expect(countdown("2026-12-08T12:00:00", .newYear).ornaments == 1)
    #expect(countdown("2026-12-31T18:00:00", .newYear).phase == .lastDay(secondsLeft: 21_600))
    #expect(countdown("2027-01-01T08:00:00", .newYear).phase == .holiday)
    #expect(countdown("2027-01-15T12:00:00", .newYear).ornaments == 24 && countdown("2027-01-16T12:00:00", .newYear).ornaments == 0)
}
@Test func earlyInJanuaryTheCountAimsAtTheNextHoliday() {
    let christmas = countdown("2027-01-03T12:00:00")
    #expect(christmas.phase == .days(356) && christmas.daysLeft == 356 && christmas.daysSince == 9)
    #expect(christmas.ornaments == 24 && christmas.gifts == 3 && !christmas.isAdvent)        // the tree still stays decorated
    #expect(countdown("2027-01-03T00:00:00").daysLeft == 356 && countdown("2027-01-03T23:59:59").daysLeft == 356)
    let newYear = countdown("2027-01-03T12:00:00", .newYear)
    #expect(newYear.phase == .days(363) && newYear.daysSince == 2)
    #expect(countdown("2028-01-03T12:00:00").daysLeft == 357)                                 // 2028 has February 29
}
@Test func daysFollowTheLocalCalendar() {
    let instant = date("2026-12-24T12:00:00", "UTC")
    #expect(Countdown(now: instant, holiday: .christmas, calendar: calendar("Pacific/Auckland")).phase == .holiday)
    #expect(Countdown(now: instant, holiday: .christmas, calendar: calendar("America/Los_Angeles")).phase == .lastDay(secondsLeft: 72_000))
}
@Test func holidaysAreGregorianDatesWhateverTheRegionCalendar() {
    ([.persian, .hebrew, .islamicUmmAlQura, .buddhist, .japanese] as [Calendar.Identifier]).forEach { identifier in
        var c = Calendar(identifier: identifier); c.timeZone = TimeZone(identifier: "Europe/Warsaw")!
        #expect(Countdown(now: date("2026-12-24T23:59:30"), holiday: .christmas, calendar: c).phase == .lastDay(secondsLeft: 30))
        #expect(Countdown(now: date("2026-12-01T12:00:00"), holiday: .christmas, calendar: c).daysLeft == 24)
        #expect(Countdown(now: date("2027-01-01T08:00:00"), holiday: .newYear, calendar: c).phase == .holiday)
        #expect(Countdown(now: date("2027-01-09T00:00:00"), holiday: .christmas, calendar: c).daysSince == 15)
    }
}
