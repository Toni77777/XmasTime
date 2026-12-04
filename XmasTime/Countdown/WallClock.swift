import Foundation

nonisolated struct WallClock {
    static let fakeDateKey = "fakeDate"

    let offset: TimeInterval

    init(offset: TimeInterval = 0) {
        self.offset = offset
    }

    /// Reads the default `fakeDate` ("yyyy-MM-dd'T'HH:mm:ss", local time in `timeZone`) and makes the clock show it at `now`;
    /// offset 0 when it is missing or unreadable.
    init(defaults: UserDefaults, now: Date, timeZone: TimeZone) {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        if let text = defaults.object(forKey: WallClock.fakeDateKey) as? String, let fake = formatter.date(from: text) {
            offset = fake.timeIntervalSince(now)
        } else {
            offset = 0
        }
    }

    func date(at real: Date) -> Date { real + offset }
}
