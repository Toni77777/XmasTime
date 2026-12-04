import Foundation
import Testing
@testable import XmasTime

@Test func daysUsePluralForms() {
    #expect(SignText.daysTitle(1) == "1 day" && SignText.daysTitle(2) == "2 days")
    #expect(SignText.daysTitle(23) == "23 days" && SignText.daysTitle(364) == "364 days")
}
@Test func theSignSaysHowLongIsLeft() {
    #expect(SignText.message(for: .days(23), holiday: .christmas) == SignMessage(title: "23 days", subtitle: "until Christmas"))
    #expect(SignText.message(for: .days(5), holiday: .newYear) == SignMessage(title: "5 days", subtitle: "until New Year"))
    #expect(SignText.message(for: .lastDay(secondsLeft: 3_725), holiday: .christmas) == SignMessage(title: "01:02:05", subtitle: "until Christmas"))
    #expect(SignText.message(for: .lastDay(secondsLeft: 86_400), holiday: .christmas).title == "24:00:00")
}
@Test func theHolidayAndTheFireworksBringGreetings() {
    #expect(SignText.message(for: .holiday, holiday: .christmas) == SignMessage(title: "Merry Christmas!", subtitle: nil))
    #expect(SignText.message(for: .holiday, holiday: .newYear) == SignMessage(title: "Happy New Year!", subtitle: nil))
    #expect(SignText.message(for: .days(358), holiday: .christmas, newYearGreeting: true) == SignMessage(title: "Happy New Year!", subtitle: nil))
}
@Test func theBubbleExplainsTheDockIcon() {
    let lines = SignText.bubbleLines()
    #expect(lines.count == 3 && lines.joined(separator: " ").contains("Dock"))
}
@Test func theMenuBarShowsTheDaysLeft() {
    var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Warsaw")!
    func count(_ day: Int, _ hour: Int = 12) -> String {
        SignText.dayCount(for: Countdown(now: c.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!, holiday: .christmas, calendar: c))
    }
    #expect(count(3) == "22" && count(24) == "1" && count(25) == "")
}
@Test func onJanuaryThirdTheSignAndTheMenuBarCountToTheNextChristmas() {
    var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Warsaw")!
    let countdown = Countdown(now: c.date(from: DateComponents(year: 2027, month: 1, day: 3, hour: 12))!, holiday: .christmas, calendar: c)
    #expect(SignText.message(for: countdown.phase, holiday: .christmas) == SignMessage(title: "356 days", subtitle: "until Christmas"))
    #expect(SignText.dayCount(for: countdown) == "356")
}
