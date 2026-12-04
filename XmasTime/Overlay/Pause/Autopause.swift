import Foundation

/// How hot the Mac runs, in the system's four steps.
enum ThermalLevel: Int, Comparable {
    case nominal
    case fair
    case serious
    case critical

    init(_ state: ProcessInfo.ThermalState) {
        switch state {
        case .nominal: self = .nominal
        case .fair: self = .fair
        case .serious: self = .serious
        case .critical: self = .critical
        @unknown default: self = .critical      // a step added later is taken as the hottest
        }
    }

    static func < (lhs: ThermalLevel, rhs: ThermalLevel) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// The state of the Mac that can pause the snow or slow it down.
struct SystemConditions: Equatable {
    var isLowPowerMode = false
    var isOnBattery = false
    var isScreenLocked = false
    var isSessionInactive = false
    var areScreensAsleep = false
    var thermal: ThermalLevel = .nominal
    var reducesMotion = false
}

/// Why the snow is paused, in order of priority.
enum AutopauseReason: CaseIterable, Equatable {
    case screenLocked
    case screensAsleep
    case heat
    case lowPowerMode
    case battery
    /// Decided by the overlay per screen, never by the rules.
    case fullScreen
}

/// The user's pause switches applied to the state of the Mac.
struct AutopauseRules: Equatable {
    var pausesInLowPowerMode = true
    var pausesOnBattery = false

    /// The reason to pause, the first that applies in the order screenLocked, screensAsleep, heat, lowPowerMode,
    /// battery; nil when none does. An inactive session counts as a locked screen; heat means critical.
    func reason(for conditions: SystemConditions) -> AutopauseReason? {
        if conditions.isScreenLocked || conditions.isSessionInactive { return .screenLocked }
        if conditions.areScreensAsleep { return .screensAsleep }
        if conditions.thermal == .critical { return .heat }
        if pausesInLowPowerMode, conditions.isLowPowerMode { return .lowPowerMode }
        if pausesOnBattery, conditions.isOnBattery { return .battery }
        return nil
    }
}
