import Foundation
@testable import XmasTime

/// Readings a test sets by hand.
final class FakeReadings {
    var lowPower = false, battery = false, thermal = ThermalLevel.nominal, reducesMotion = false
    var batteryReads = 0
}

/// A monitor on private notification centers that reads only `readings`, never the Mac's own state; its battery poll only yields.
func quietMonitor(_ readings: FakeReadings = FakeReadings(), center: NotificationCenter = NotificationCenter(),
                  workspaceCenter: NotificationCenter = NotificationCenter(),
                  distributedCenter: NotificationCenter = NotificationCenter(), simulatesLowPowerMode: Bool = false) -> SystemMonitor {
    let fake = SystemReadings(isLowPowerMode: { readings.lowPower },
                              isOnBattery: { readings.batteryReads += 1; return readings.battery },
                              thermal: { readings.thermal }, reducesMotion: { readings.reducesMotion })
    return SystemMonitor(readings: fake, center: center, workspaceCenter: workspaceCenter, distributedCenter: distributedCenter,
                         batteryPoll: RepeatingTask(pause: { await Task.yield() }), simulatesLowPowerMode: simulatesLowPowerMode)
}

/// Sleeps 10 ms at a time until `done` or `tries` sleeps (2 s by default) have passed.
func eventually(tries: Int = 200, _ done: () -> Bool) async {
    for _ in 0..<tries {
        if done() { return }
        try? await Task.sleep(for: .milliseconds(10))
    }
}
