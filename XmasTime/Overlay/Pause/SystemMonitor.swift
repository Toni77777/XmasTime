import AppKit
import IOKit.ps

/// Where the monitor reads the state that no notification carries; tests pass their own.
struct SystemReadings {
    var isLowPowerMode: () -> Bool = { ProcessInfo.processInfo.isLowPowerModeEnabled }
    var isOnBattery: () -> Bool = { PowerSource.isOnBattery() ?? false }
    var thermal: () -> ThermalLevel = { ThermalLevel(ProcessInfo.processInfo.thermalState) }
    var reducesMotion: () -> Bool = { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
}

/// The Mac's power sources, read through IOKit.
enum PowerSource {
    /// True on battery, false on mains power, nil when the power sources cannot be read.
    static func isOnBattery() -> Bool? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let type = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() else { return nil }
        return type as String == kIOPMBatteryPowerKey
    }
}

/// Follows the state of the Mac that pauses the snow or slows it down: Low Power Mode, heat, Reduce Motion, sleeping
/// displays, a locked screen or an inactive session, and the power source while it is watched.
final class SystemMonitor {
    static let screenLocked = Notification.Name("com.apple.screenIsLocked")
    static let screenUnlocked = Notification.Name("com.apple.screenIsUnlocked")
    /// A hidden default (`-simulateLowPowerMode YES`) under which Low Power Mode always reads as on.
    static let simulateLowPowerModeKey = "simulateLowPowerMode"

    private(set) var conditions = SystemConditions() {
        didSet {
            guard conditions != oldValue else { return }
            onChange?()
        }
    }
    /// Called after every actual change of `conditions`.
    var onChange: (() -> Void)?
    /// False at first. True reads the power source at once and then on every poll; false stops polling and clears `isOnBattery`.
    var watchesBattery = false {
        didSet {
            guard watchesBattery != oldValue else { return }
            if watchesBattery {
                readBattery()
                batteryPoll.start { [weak self] in self?.readBattery() }
            } else {
                batteryPoll.stop()
                conditions.isOnBattery = false
            }
        }
    }

    private let readings: SystemReadings
    private let center: NotificationCenter
    private let workspaceCenter: NotificationCenter
    private let distributedCenter: NotificationCenter
    private let batteryPoll: RepeatingTask
    private let simulatesLowPowerMode: Bool
    private var following: [Task<Void, Never>] = []

    init(readings: SystemReadings = SystemReadings(), center: NotificationCenter = .default,
         workspaceCenter: NotificationCenter = NSWorkspace.shared.notificationCenter,
         distributedCenter: NotificationCenter = DistributedNotificationCenter.default(),
         batteryPoll: RepeatingTask = RepeatingTask(every: .seconds(20)),
         simulatesLowPowerMode: Bool = UserDefaults.standard.bool(forKey: SystemMonitor.simulateLowPowerModeKey)) {
        self.readings = readings
        self.center = center
        self.workspaceCenter = workspaceCenter
        self.distributedCenter = distributedCenter
        self.batteryPoll = batteryPoll
        self.simulatesLowPowerMode = simulatesLowPowerMode
    }

    isolated deinit {
        following.forEach { $0.cancel() }
    }

    /// Reads the Low Power Mode, thermal and Reduce Motion state, then follows the notifications. A second call does nothing.
    func start() {
        guard following.isEmpty else { return }
        let readings = readings, simulatesLowPowerMode = simulatesLowPowerMode
        let isLowPowerMode = { simulatesLowPowerMode || readings.isLowPowerMode() }
        following = [
            follow(.NSProcessInfoPowerStateDidChange, on: center) { $0.isLowPowerMode = isLowPowerMode() },
            follow(ProcessInfo.thermalStateDidChangeNotification, on: center) { $0.thermal = readings.thermal() },
            // A missed unlock must not keep the snow paused past the next time the app is brought forward.
            follow(NSApplication.didBecomeActiveNotification, on: center) { $0.isScreenLocked = false; $0.isSessionInactive = false },
            follow(NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, on: workspaceCenter) {
                $0.reducesMotion = readings.reducesMotion()
            },
            follow(NSWorkspace.screensDidSleepNotification, on: workspaceCenter) { $0.areScreensAsleep = true },
            follow(NSWorkspace.screensDidWakeNotification, on: workspaceCenter) { $0.areScreensAsleep = false },
            follow(NSWorkspace.sessionDidResignActiveNotification, on: workspaceCenter) { $0.isSessionInactive = true },
            follow(NSWorkspace.sessionDidBecomeActiveNotification, on: workspaceCenter) { $0.isSessionInactive = false },
            follow(Self.screenLocked, on: distributedCenter) { $0.isScreenLocked = true },
            follow(Self.screenUnlocked, on: distributedCenter) { $0.isScreenLocked = false }
        ]
        var read = conditions
        read.isLowPowerMode = isLowPowerMode()
        read.thermal = readings.thermal()
        read.reducesMotion = readings.reducesMotion()
        conditions = read
    }

    /// Applies `change` to the conditions on every notification named `name` posted to `center`.
    private func follow(_ name: Notification.Name, on center: NotificationCenter,
                        _ change: @escaping (inout SystemConditions) -> Void) -> Task<Void, Never> {
        center.follow(name) { [weak self] _ in
            guard let self else { return }
            change(&conditions)
        }
    }

    private func readBattery() {
        conditions.isOnBattery = readings.isOnBattery()
    }
}
