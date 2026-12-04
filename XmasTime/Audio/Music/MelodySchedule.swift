import Foundation

nonisolated enum MelodySchedule {
    /// The hour (0...23 in `calendar`) of a full hour in (previous, now], when 0 < now - previous <= EventSchedule.maxGap; else nil.
    static func fullHour(from previous: Date, to now: Date, calendar: Calendar) -> Int? {
        let gap = now.timeIntervalSince(previous)
        guard gap > 0, gap <= EventSchedule.maxGap,
              let start = calendar.dateInterval(of: .hour, for: now)?.start,
              start > previous, start <= now else { return nil }
        return calendar.component(.hour, from: start)
    }
}
