import Foundation

nonisolated enum CountdownPhase: Equatable {
    case days(Int)
    case lastDay(secondsLeft: Int)
    case holiday
}

nonisolated struct Countdown: Equatable {
    static let fullTreeDays = 14

    let phase: CountdownPhase
    let daysLeft: Int
    let daysSince: Int

    init(now: Date, holiday: Holiday, calendar: Calendar) {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let today = gregorian.startOfDay(for: now)
        let year = gregorian.component(.year, from: today)
        func start(of year: Int) -> Date {
            gregorian.date(from: DateComponents(year: year, month: holiday.month, day: holiday.day))
                .map { gregorian.startOfDay(for: $0) } ?? today
        }
        let thisYear = start(of: year)
        let next = thisYear >= today ? thisYear : start(of: year + 1)
        let last = thisYear <= today ? thisYear : start(of: year - 1)
        daysLeft = gregorian.dateComponents([.day], from: today, to: next).day ?? 0
        daysSince = gregorian.dateComponents([.day], from: last, to: today).day ?? 0
        switch daysLeft {
        case 0: phase = .holiday
        case 1: phase = .lastDay(secondsLeft: Int(next.timeIntervalSince(now).rounded(.up)))
        default: phase = .days(daysLeft)
        }
    }

    private var isDecorated: Bool { (0...Countdown.fullTreeDays).contains(daysSince) }

    var ornaments: Int { isDecorated ? 24 : min(max(25 - daysLeft, 0), 24) }

    var gifts: Int { isDecorated ? 3 : [7, 4, 1].filter { $0 >= daysLeft }.count }

    var starIsBright: Bool { daysLeft <= 1 }

    /// From the day of the first ornament to the eve of the holiday, outside the two weeks the tree stays decorated.
    var isAdvent: Bool { (1...24).contains(daysLeft) && daysSince > Countdown.fullTreeDays }
}
