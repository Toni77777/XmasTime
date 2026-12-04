import Foundation

/// Plays the melody of the hour on every full hour seen live while active, by reading the clock once a second.
final class HourlyMelody {
    private let player: MelodyPlayer
    private let calendar: Calendar
    private let now: () -> Date
    private let ticks: RepeatingTask
    private var lastReading: Date?

    init(player: MelodyPlayer, calendar: Calendar, now: @escaping () -> Date, ticks: RepeatingTask = RepeatingTask(every: .seconds(1))) {
        self.player = player
        self.calendar = calendar
        self.now = now
        self.ticks = ticks
    }

    /// False at first. True reads the clock and starts the ticks; false stops them and the phrase sounding.
    /// Setting the value it already has does nothing, so the previous reading is kept.
    var isActive = false {
        didSet {
            guard isActive != oldValue else { return }
            if isActive {
                lastReading = now()
                ticks.start { [weak self] in self?.check() }
            } else {
                ticks.stop()
                lastReading = nil
                player.stop()
            }
        }
    }

    /// Reads the clock; plays the melody of hour h when a full hour h lies between the last reading and this one.
    func check() {
        guard isActive, let previous = lastReading else { return }
        let reading = now()
        lastReading = reading
        if let hour = MelodySchedule.fullHour(from: previous, to: reading, calendar: calendar) {
            player.play(.forHour(hour))
        }
    }
}
