import Foundation

/// The shows that greet a launch: the snowman's bubble once per Mac, and in advent the newest ornament popping
/// at the day's first launch. Each is remembered only once `play` has taken it, so a show that could not be
/// shown comes at the next launch.
enum LaunchShows {
    static func play(memory: LaunchMemory, now: Date, holiday: Holiday, calendar: Calendar,
                     play: (SceneEvents.Show) -> Bool) {
        if memory.isFirstRun, play(.bubble) { memory.recordFirstRun() }
        let today = LaunchMemory.dayKey(for: now, calendar: calendar)
        if memory.isNewDay(today),
           Countdown(now: now, holiday: holiday, calendar: calendar).isAdvent,
           play(.ornamentPop) {
            memory.recordDay(today)
        }
    }
}
