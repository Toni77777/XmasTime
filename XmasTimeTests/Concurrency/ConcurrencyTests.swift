import Foundation
import Testing
@testable import XmasTime

private final class Counter { var value = 0 }

private func yielding() -> RepeatingTask { RepeatingTask(pause: { await Task.yield() }) }

private func settle(_ turns: Int = 10) async {
    for _ in 0..<turns { await Task.yield() }
}

private func wait(until done: () -> Bool) async {
    var turns = 0
    while !done(), turns < 100 {
        await Task.yield()
        turns += 1
    }
}

@Test func aRepeatingTaskRunsUntilItIsStopped() async {
    let task = yielding(), counter = Counter()
    task.start { counter.value += 1 }
    await wait { counter.value >= 3 }
    #expect(counter.value >= 3 && task.isRunning)
    task.stop()
    let stopped = counter.value
    await settle()
    #expect(counter.value == stopped && !task.isRunning)
}

@Test func aRepeatingTaskCanStopItself() async {
    let task = yielding(), counter = Counter()
    task.start { [weak task] in
        counter.value += 1
        if counter.value == 2 { task?.stop() }
    }
    await settle(20)
    #expect(counter.value == 2 && !task.isRunning)
}

@Test func startingAgainReplacesTheAction() async {
    let task = yielding(), first = Counter(), second = Counter()
    task.start { first.value += 1 }
    await wait { first.value >= 1 }
    task.start { second.value += 1 }
    let before = first.value
    await wait { second.value >= 2 }
    #expect(first.value == before && second.value >= 2)
}

@Test func aReleasedRepeatingTaskStops() async {
    var task: RepeatingTask? = yielding()
    let counter = Counter()
    task?.start { counter.value += 1 }
    await wait { counter.value >= 1 }
    task = nil
    let before = counter.value
    await settle()
    #expect(counter.value == before)
}

@Test func followingStartsAtOnce() async {
    let center = NotificationCenter(), name = Notification.Name("followingStartsAtOnce"), counter = Counter()
    let task = center.follow(name) { _ in counter.value += 1 }
    center.post(name: name, object: nil)
    center.post(name: name, object: nil)
    await wait { counter.value == 2 }
    #expect(counter.value == 2)
    task.cancel()
    center.post(name: name, object: nil)
    await settle()
    #expect(counter.value == 2)
}

@Test func theNotificationReachesTheAction() async {
    let center = NotificationCenter(), name = Notification.Name("theNotificationReachesTheAction")
    let sender = NSObject(), seen = Counter()
    var received: AnyObject?
    let task = center.follow(name) { notification in
        received = notification.object as AnyObject?
        seen.value += 1
    }
    center.post(name: name, object: sender)
    await wait { seen.value == 1 }
    #expect(received === sender)
    task.cancel()
}

@Test func aDeadlineOnScheduleFollowsThePreviousOne() {
    let clock = ContinuousClock(), start = clock.now, interval = Duration.milliseconds(33)
    let next = RepeatingTask.nextDeadline(after: start, interval: interval, now: start + .milliseconds(10))
    #expect(next == start + interval)
}

@Test func aDeadlineBehindScheduleStartsFromNow() {
    let clock = ContinuousClock(), start = clock.now, interval = Duration.milliseconds(33)
    let now = start + .milliseconds(500)
    #expect(RepeatingTask.nextDeadline(after: start, interval: interval, now: now) == now + interval)
}

@Test func aReleasedSleepingRepeatingTaskFreesItsAction() async {
    final class Probe {}
    var task: RepeatingTask? = RepeatingTask(every: .seconds(3600))
    var probe: Probe? = Probe()
    weak let watched = probe
    task?.start { [probe] in _ = probe }
    probe = nil
    await settle(3)
    task = nil
    await wait { watched == nil }
    #expect(watched == nil)
}

@Test func everyStartAsksForAPauseOfItsOwn() async {
    let made = Counter(), counter = Counter()
    let task = RepeatingTask(makePause: {
        made.value += 1
        return { await Task.yield() }
    })
    task.start { counter.value += 1 }
    task.stop()
    task.start { counter.value += 1 }
    await wait { counter.value >= 1 }
    task.stop()
    #expect(made.value == 2)
}
