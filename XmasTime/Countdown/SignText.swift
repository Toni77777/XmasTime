import Foundation

nonisolated struct SignMessage: Equatable {
    var title: String
    var subtitle: String?
}

nonisolated enum SignText {
    static func daysTitle(_ days: Int) -> String {
        String(localized: "sign.days", defaultValue: "\(days) days",
               comment: "Sign title: the number of days left until the holiday; the catalog gives each plural form")
    }

    /// The days left as a bare number for the menu bar: empty on the holiday itself.
    static func dayCount(for countdown: Countdown) -> String {
        switch countdown.phase {
        case .days(let days): return String(days)
        case .lastDay: return "1"
        case .holiday: return ""
        }
    }

    static func message(for phase: CountdownPhase, holiday: Holiday, newYearGreeting: Bool = false) -> SignMessage {
        if newYearGreeting { return SignMessage(title: newYear, subtitle: nil) }
        let subtitle = holiday == .newYear ? untilNewYear : untilChristmas
        switch phase {
        case .days(let days):
            return SignMessage(title: daysTitle(days), subtitle: subtitle)
        case .lastDay(let secondsLeft):
            let seconds = max(secondsLeft, 0)
            let clock = String(format: "%02d:%02d:%02d", seconds / 3600, seconds % 3600 / 60, seconds % 60)
            return SignMessage(title: clock, subtitle: subtitle)
        case .holiday:
            return SignMessage(title: holiday == .newYear ? newYear : christmas, subtitle: nil)
        }
    }

    static func bubbleLines() -> [String] {
        String(localized: "bubble.firstRun", defaultValue: "Hi! Click the snowflake\nin the Dock to turn\nthe snow off.",
               comment: "Speech bubble shown once at first launch, already split into three lines")
            .components(separatedBy: "\n")
    }

    private static var untilChristmas: String {
        String(localized: "sign.untilChristmas", defaultValue: "until Christmas",
               comment: "Sign subtitle under the time left until Christmas")
    }
    private static var untilNewYear: String {
        String(localized: "sign.untilNewYear", defaultValue: "until New Year",
               comment: "Sign subtitle under the time left until New Year")
    }
    private static var christmas: String {
        String(localized: "greeting.christmas", defaultValue: "Merry Christmas!",
               comment: "Sign greeting on Christmas day")
    }
    private static var newYear: String {
        String(localized: "greeting.newYear", defaultValue: "Happy New Year!",
               comment: "Sign greeting on New Year's day and during the New Year fireworks")
    }
}
