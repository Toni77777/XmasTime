import Foundation

nonisolated enum ScheduledEvent: Equatable {
    case newDay
    case fireworks
    case starFlare
    case sleigh
}

nonisolated enum EventSchedule {
    static let maxGap: TimeInterval = 2

    /// The events whose moment lies in (previous, now], in the order newDay, fireworks, starFlare, sleigh.
    /// Empty unless 0 < now - previous <= maxGap. The fireworks come at New Year's midnight and the star flares at
    /// Christmas midnight, whichever holiday the sign counts to.
    static func events(from previous: Date, to now: Date, calendar: Calendar) -> [ScheduledEvent] {
        let gap = now.timeIntervalSince(previous)
        guard gap > 0, gap <= maxGap else { return [] }
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone

        var result: [ScheduledEvent] = []
        var midnight: Date?
        if let next = gregorian.nextDate(after: previous, matching: DateComponents(hour: 0, minute: 0, second: 0),
                                         matchingPolicy: .nextTime), next <= now {
            midnight = next
            result.append(.newDay)
            let parts = gregorian.dateComponents([.month, .day], from: next)
            if parts.month == Holiday.newYear.month, parts.day == Holiday.newYear.day { result.append(.fireworks) }
            if parts.month == Holiday.christmas.month, parts.day == Holiday.christmas.day { result.append(.starFlare) }
        }
        if let hour = gregorian.nextDate(after: previous, matching: DateComponents(minute: 0, second: 0),
                                         matchingPolicy: .nextTime), hour <= now {
            let bringsFireworks = hour == midnight && result.contains(.fireworks)
            if !bringsFireworks { result.append(.sleigh) }
        }
        return result
    }
}
