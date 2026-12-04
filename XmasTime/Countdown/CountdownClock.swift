import Foundation

/// Follows the wall clock for the scene: keeps the countdown current and, once per wall-clock second,
/// reports the scheduled moments that have just passed.
nonisolated struct CountdownClock {
    struct Reading: Equatable {
        /// The scheduled moments between the previous reading and this one.
        var events: [ScheduledEvent] = []
        /// A new day began and the tree has one more ornament than before.
        var addsOrnament = false
    }

    /// A new holiday is counted for at the next reading, also within the same wall-clock second.
    var holiday: Holiday {
        didSet { if holiday != oldValue { countdownSecond = nil } }
    }
    let calendar: Calendar
    /// The countdown at the last reading's second; nil before the first reading.
    private(set) var countdown: Countdown?
    /// The wall clock at the last reading; nil before the first.
    private var lastDate: Date?
    /// The wall-clock second `countdown` was made for.
    private var countdownSecond: TimeInterval?

    init(holiday: Holiday, calendar: Calendar) {
        self.holiday = holiday
        self.calendar = calendar
    }

    /// Reads the wall clock at `now` and, once per wall-clock second, reports what the schedule brought and keeps the
    /// countdown current. Every scheduled moment is a whole second, so it can only lie between the last reading of one
    /// wall-clock second and the first reading of a later one: checking that gap alone finds every event, and the
    /// schedule's rule for gaps (above 0 and at most 2 seconds) applies to the gap between those two consecutive readings.
    /// A reading within the same second returns an empty `Reading`, which allocates nothing.
    mutating func read(_ now: Date) -> Reading {
        let second = floor(now.timeIntervalSinceReferenceDate)
        let previous = lastDate
        if previous != nil, countdownSecond == nil { countDown(at: now) }
        lastDate = now
        var reading = Reading()
        if let previous {
            guard second != floor(previous.timeIntervalSinceReferenceDate) else { return reading }
            reading.events = EventSchedule.events(from: previous, to: now, calendar: calendar)
            if reading.events.contains(.newDay) {
                let ornamentsBefore = countdown?.ornaments ?? 0
                countDown(at: now)
                reading.addsOrnament = (countdown?.ornaments ?? 0) > ornamentsBefore
            }
        }
        if second != countdownSecond { countDown(at: now) }
        return reading
    }

    /// Forgets the last reading and the countdown.
    mutating func reset() {
        lastDate = nil
        countdown = nil
        countdownSecond = nil
    }

    private mutating func countDown(at now: Date) {
        countdown = Countdown(now: now, holiday: holiday, calendar: calendar)
        countdownSecond = floor(now.timeIntervalSinceReferenceDate)
    }
}
