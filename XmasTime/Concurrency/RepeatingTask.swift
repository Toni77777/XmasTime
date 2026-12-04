/// Runs an action on the main actor again and again with a pause before each run, until it is stopped or released.
final class RepeatingTask {
    private let makePause: () -> () async -> Void
    private var task: Task<Void, Never>?

    /// `pause` is awaited before every run; tests pass one that only yields.
    convenience init(pause: @escaping () async -> Void) { self.init(makePause: { pause }) }

    /// Every `start` asks for a pause of its own, so state a pause keeps (a schedule) begins afresh with each start.
    init(makePause: @escaping () -> () async -> Void) { self.makePause = makePause }

    /// Runs on a fixed schedule: one run every `interval`, however late each wake-up is. After a stall the schedule
    /// starts again from now, with no burst of catch-up runs.
    convenience init(every interval: Duration) {
        let clock = ContinuousClock()
        self.init(makePause: {
            let schedule = Schedule()
            return {
                if Task.isCancelled { return }
                let now = clock.now
                let next = schedule.deadline.map { Self.nextDeadline(after: $0, interval: interval, now: now) } ?? now + interval
                schedule.deadline = next
                try? await Task.sleep(until: next, clock: clock)
            }
        })
    }

    private final class Schedule {
        var deadline: ContinuousClock.Instant?
    }

    /// The deadline after `previous`: one `interval` later when that is still ahead, else one `interval` from `now`.
    nonisolated static func nextDeadline(
        after previous: ContinuousClock.Instant, interval: Duration, now: ContinuousClock.Instant) -> ContinuousClock.Instant {
        let next = previous + interval
        return next > now ? next : now + interval
    }

    deinit { task?.cancel() }

    var isRunning: Bool { task != nil }

    /// Starts running `action`, in place of an action started before. The action must not hold its owner strongly.
    func start(_ action: @escaping () -> Void) {
        stop()
        let pause = makePause()
        task = Task {
            while true {
                await pause()
                if Task.isCancelled { return }
                action()
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
    }
}
