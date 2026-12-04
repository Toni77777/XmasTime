import Foundation

/// The melodies' policy: the volume, the hourly melody running only while its switch is on and the snow is shown, the
/// phrase stopping when either ends, and the Play button's turn through the melodies.
final class MelodyController {
    let player: MelodyPlayer
    let hourly: HourlyMelody
    private var gate = MelodyGate()
    /// The melody the Play button plays next; nil until its first press.
    private var nextPreview: MelodyID?
    private let localTime: LocalTime

    init(player: MelodyPlayer, localTime: LocalTime, ticks: RepeatingTask = RepeatingTask(every: .seconds(1))) {
        self.player = player
        self.localTime = localTime
        hourly = HourlyMelody(player: player, calendar: localTime.calendar, now: { localTime.now }, ticks: ticks)
    }

    /// Hands the volume to the player, runs the hourly melody exactly while `switchedOn && snowShown`, and stops the
    /// phrase when the gate says so, so a preview played with the snow off or paused survives a change of any other
    /// setting.
    func apply(volume: Double, switchedOn: Bool, snowShown: Bool) {
        player.volume = volume
        hourly.isActive = switchedOn && snowShown
        if gate.update(shown: snowShown, switchedOn: switchedOn) { player.stop() }
    }

    /// Plays the next hour's melody, then the following ones on later presses, at the current volume, whether or not
    /// the switch is on or the snow is shown.
    func playNext() {
        let hour = localTime.calendar.component(.hour, from: localTime.now)
        let melody = nextPreview ?? .forHour(hour + 1)
        player.play(melody)
        nextPreview = melody.next
    }

    /// Stops the phrase and waits for the engine, so it ends in order rather than with the process exit (the same reason
    /// as in `AppDelegate.applicationWillTerminate`).
    func stopAndWait() {
        player.stopAndWait()
    }
}
