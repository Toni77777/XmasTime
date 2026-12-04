import Foundation

nonisolated enum Holiday: String, CaseIterable {
    case christmas
    case newYear

    var month: Int {
        switch self {
        case .christmas: 12
        case .newYear: 1
        }
    }

    var day: Int {
        switch self {
        case .christmas: 25
        case .newYear: 1
        }
    }
}

nonisolated extension Holiday {
    /// The holiday's day and month as the system writes them in `locale`: Gregorian, GMT, `.month(.wide).day()`.
    func dayText(locale: Locale) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: .gmt).month(.wide).day()
        return calendar.date(from: DateComponents(year: 2001, month: month, day: day)).map { $0.formatted(style) } ?? ""
    }

    /// The picker's title from the catalog ("Christmas (%@)" in English) with `dayText(locale:)` in it.
    func title(locale: Locale) -> String {
        let day = dayText(locale: locale)
        return switch self {
        case .christmas:
            String(localized: "settings.holiday.christmas", defaultValue: "Christmas (\(day))",
                   comment: "Settings, Countdown: holiday picker, Christmas on December 25; %@ is the day and month, written by the system")
        case .newYear:
            String(localized: "settings.holiday.newYear", defaultValue: "New Year (\(day))",
                   comment: "Settings, Countdown: holiday picker, New Year on January 1; %@ is the day and month, written by the system")
        }
    }
}
