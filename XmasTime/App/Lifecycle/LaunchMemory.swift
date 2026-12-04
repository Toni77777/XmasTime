import Foundation

/// What the app remembers from one launch to the next: whether the snowman has greeted this Mac,
/// and the day of the last launch.
final class LaunchMemory {
    static let bubbleShownKey = "bubbleShown"
    static let ornamentDayKey = "ornamentDay"

    private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    /// True until `recordFirstRun()` is called on this Mac.
    var isFirstRun: Bool { !defaults.bool(forKey: Self.bubbleShownKey) }

    func recordFirstRun() {
        defaults.set(true, forKey: Self.bubbleShownKey)
    }

    /// True when `day` differs from the day recorded last.
    func isNewDay(_ day: String) -> Bool {
        defaults.string(forKey: Self.ornamentDayKey) != day
    }

    func recordDay(_ day: String) {
        defaults.set(day, forKey: Self.ornamentDayKey)
    }

    /// True the first time it is asked on this Mac, false ever after.
    func takeFirstRun() -> Bool {
        guard isFirstRun else { return false }
        recordFirstRun()
        return true
    }

    /// True when `day` differs from the day recorded last; records `day`.
    func takeNewDay(_ day: String) -> Bool {
        guard isNewDay(day) else { return false }
        recordDay(day)
        return true
    }

    /// The Gregorian date of `date` in the calendar's time zone, as "yyyy-MM-dd".
    static func dayKey(for date: Date, calendar: Calendar) -> String {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let parts = gregorian.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}
