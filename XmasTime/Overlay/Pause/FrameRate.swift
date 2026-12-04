import Foundation

/// The frames per second a view asks for.
enum FrameRate {
    static let standard = 60
    /// Hidden default for comparing frame rates, e.g. `open -n XmasTime.app --args -frameRate 30`.
    static let baseKey = "frameRate"
    static let resting = 2

    /// 30 when the stored value is 30, otherwise `standard`.
    static func base(from defaults: UserDefaults) -> Int {
        defaults.integer(forKey: baseKey) == 30 ? 30 : standard
    }

    /// `resting` while the screen rests; half of `base` (at least 1) from serious heat; otherwise `base`.
    static func preferred(base: Int, thermal: ThermalLevel, resting: Bool) -> Int {
        if resting { return Self.resting }
        return thermal >= .serious ? max(base / 2, 1) : base
    }
}
