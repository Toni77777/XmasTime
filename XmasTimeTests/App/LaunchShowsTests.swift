import Foundation
import Testing
@testable import XmasTime

private func warsaw() -> Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Warsaw")!; return c }

private func at(_ iso: String) -> Date {
    let formatter = DateFormatter()
    formatter.calendar = warsaw()
    formatter.timeZone = warsaw().timeZone
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
    return formatter.date(from: iso)!
}

private func withMemory(_ name: String, _ body: (LaunchMemory) -> Void) {
    let suite = "LaunchShowsTests.\(name)"
    let defaults = UserDefaults(suiteName: suite)!
    defaults.removePersistentDomain(forName: suite)
    body(LaunchMemory(defaults: defaults))
    defaults.removePersistentDomain(forName: suite)
}

private func launch(_ memory: LaunchMemory, _ iso: String, answering answer: Bool) -> [SceneEvents.Show] {
    var asked: [SceneEvents.Show] = []
    LaunchShows.play(memory: memory, now: at(iso), holiday: .christmas, calendar: warsaw()) { show in
        asked.append(show)
        return answer
    }
    return asked
}

@Test func theBubbleIsAskedForUntilItIsTaken() {
    withMemory("bubble") { memory in
        #expect(launch(memory, "2026-12-26T12:00:00", answering: false).contains(.bubble))
        #expect(memory.isFirstRun)
        #expect(launch(memory, "2026-12-26T12:00:00", answering: true).contains(.bubble))
        #expect(!memory.isFirstRun)
        #expect(!launch(memory, "2026-12-26T12:00:00", answering: true).contains(.bubble))
    }
}

@Test func theOrnamentPopsAtTheFirstLaunchOfAnAdventDay() {
    withMemory("advent") { memory in
        #expect(launch(memory, "2026-12-03T12:00:00", answering: true) == [.bubble, .ornamentPop])
        #expect(launch(memory, "2026-12-03T12:00:00", answering: true).isEmpty)
        #expect(launch(memory, "2026-12-04T09:00:00", answering: true) == [.ornamentPop])
    }
}

@Test func anOrnamentThatWasNotShownComesAtTheNextLaunch() {
    withMemory("unseen") { memory in
        #expect(launch(memory, "2026-12-03T12:00:00", answering: false).contains(.ornamentPop))
        #expect(memory.isNewDay("2026-12-03"))
        #expect(launch(memory, "2026-12-03T12:00:00", answering: true).contains(.ornamentPop))
        #expect(!memory.isNewDay("2026-12-03"))
    }
}

@Test func outsideAdventNothingPopsAndTheDayIsNotRecorded() {
    withMemory("outside") { memory in
        #expect(!launch(memory, "2026-12-26T12:00:00", answering: true).contains(.ornamentPop))
        #expect(memory.isNewDay("2026-12-26"))
    }
}
