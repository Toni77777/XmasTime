import AppKit
import Testing
@testable import XmasTime

@Test func conditionsAreReadAtStart() {
    let r = FakeReadings(); r.lowPower = true; r.thermal = .fair; r.reducesMotion = true
    let m = quietMonitor(r); m.start()
    #expect(m.conditions == SystemConditions(isLowPowerMode: true, thermal: .fair, reducesMotion: true) && r.batteryReads == 0)
}
@Test func conditionsFollowTheirNotifications() async {
    let r = FakeReadings(), d = NotificationCenter(), w = NotificationCenter(), x = NotificationCenter()
    let m = quietMonitor(r, center: d, workspaceCenter: w, distributedCenter: x); var changes = 0
    m.onChange = { changes += 1 }
    m.start()
    r.lowPower = true; d.post(name: .NSProcessInfoPowerStateDidChange, object: nil)
    r.thermal = .serious; d.post(name: ProcessInfo.thermalStateDidChangeNotification, object: nil)
    r.reducesMotion = true; w.post(name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
    w.post(name: NSWorkspace.screensDidSleepNotification, object: nil)
    x.post(name: SystemMonitor.screenLocked, object: nil)
    w.post(name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
    let all = SystemConditions(isLowPowerMode: true, isScreenLocked: true, isSessionInactive: true, areScreensAsleep: true, thermal: .serious, reducesMotion: true)
    await eventually { m.conditions == all }
    #expect(m.conditions == all && changes == 6)
    w.post(name: NSWorkspace.screensDidWakeNotification, object: nil)
    x.post(name: SystemMonitor.screenUnlocked, object: nil)
    w.post(name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)
    w.post(name: NSWorkspace.screensDidWakeNotification, object: nil)          // changes nothing
    await eventually { m.conditions == SystemConditions(isLowPowerMode: true, thermal: .serious, reducesMotion: true) }
    #expect(m.conditions == SystemConditions(isLowPowerMode: true, thermal: .serious, reducesMotion: true) && changes == 9)
}
@Test func theAppBecomingActiveEndsALockPause() async {
    let d = NotificationCenter(), w = NotificationCenter(), x = NotificationCenter()
    let m = quietMonitor(center: d, workspaceCenter: w, distributedCenter: x); m.start()
    x.post(name: SystemMonitor.screenLocked, object: nil); w.post(name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
    await eventually { m.conditions.isScreenLocked && m.conditions.isSessionInactive }
    d.post(name: NSApplication.didBecomeActiveNotification, object: nil)
    await eventually { !m.conditions.isScreenLocked && !m.conditions.isSessionInactive }
    #expect(!m.conditions.isScreenLocked && !m.conditions.isSessionInactive)
}
@Test func theBatteryIsPolledOnlyWhileWatched() async {
    let r = FakeReadings(); r.battery = true
    let m = quietMonitor(r); m.start()
    #expect(!m.conditions.isOnBattery && r.batteryReads == 0)
    m.watchesBattery = true
    #expect(m.conditions.isOnBattery)
    let first = r.batteryReads
    m.watchesBattery = true                                                     // already watched: no second read
    #expect(r.batteryReads == first)
    r.battery = false
    await eventually { !m.conditions.isOnBattery }
    m.watchesBattery = false
    let reads = r.batteryReads
    for _ in 0..<100 { await Task.yield() }
    #expect(r.batteryReads == reads && !m.conditions.isOnBattery)
}
@Test func lowPowerModeCanBeSimulated() {
    let m = quietMonitor(simulatesLowPowerMode: true); m.start()
    #expect(m.conditions.isLowPowerMode)
}
@Test(.notOnCI("reads this Mac's power source, which a virtual Mac may not report")) func thePowerSourceCanBeReadInTheSandbox() {
    #expect(PowerSource.isOnBattery() != nil)
}
@Test func distributedNotificationsArriveInTheSandbox() async {
    final class Flag { var value = false }
    let center = DistributedNotificationCenter.default(), name = Notification.Name("pl.winter.time.test.\(UUID().uuidString)"), seen = Flag()
    let task = center.follow(name) { _ in seen.value = true }
    defer { task.cancel() }
    center.postNotificationName(name, object: nil, userInfo: nil, deliverImmediately: true)
    await eventually { seen.value }
    #expect(seen.value)
}
