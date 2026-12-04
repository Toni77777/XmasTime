import Foundation

/// The computer's local time as the app reads it: the wall clock, which `-fakeDate` moves, and the calendar whose days
/// and hours the countdown, the scene's schedule, the menu bar count and the melodies follow.
nonisolated struct LocalTime {
    let wallClock: WallClock
    let calendar: Calendar

    init(wallClock: WallClock = WallClock(defaults: .standard, now: Date(), timeZone: .current),
         calendar: Calendar = .autoupdatingCurrent) {
        self.wallClock = wallClock
        self.calendar = calendar
    }

    /// The wall clock's date now.
    var now: Date { wallClock.date(at: Date()) }
}
