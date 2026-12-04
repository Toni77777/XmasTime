import Foundation
import Testing
@testable import XmasTime

@Test func theBubbleIsShownOnce() {
    let name = "LaunchMemoryTests.bubble"; let d = UserDefaults(suiteName: name)!; d.removePersistentDomain(forName: name)
    let memory = LaunchMemory(defaults: d)
    #expect(memory.takeFirstRun() && !memory.takeFirstRun() && !LaunchMemory(defaults: d).takeFirstRun())
    d.removePersistentDomain(forName: name)
}
@Test func theOrnamentPopsOncePerDay() {
    let name = "LaunchMemoryTests.day"; let d = UserDefaults(suiteName: name)!; d.removePersistentDomain(forName: name)
    let memory = LaunchMemory(defaults: d)
    #expect(memory.takeNewDay("2026-12-03") && !memory.takeNewDay("2026-12-03") && memory.takeNewDay("2026-12-04"))
    var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Warsaw")!
    #expect(LaunchMemory.dayKey(for: Date(timeIntervalSince1970: 1_796_256_000), calendar: c) == "2026-12-03")
    d.removePersistentDomain(forName: name)
}
@Test func aShowThatWasNotSeenIsNotRecorded() {
    let name = "LaunchMemoryTests.unseen"; let d = UserDefaults(suiteName: name)!; d.removePersistentDomain(forName: name)
    let memory = LaunchMemory(defaults: d)
    #expect(memory.isFirstRun && memory.isFirstRun && LaunchMemory(defaults: d).isFirstRun)
    memory.recordFirstRun()
    #expect(!memory.isFirstRun && !LaunchMemory(defaults: d).isFirstRun)
    #expect(memory.isNewDay("2026-12-03") && memory.isNewDay("2026-12-03"))
    memory.recordDay("2026-12-03")
    #expect(!memory.isNewDay("2026-12-03") && memory.isNewDay("2026-12-04"))
    d.removePersistentDomain(forName: name)
}
