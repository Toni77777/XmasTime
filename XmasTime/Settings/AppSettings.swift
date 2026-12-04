import Foundation
import Observation

/// Every saved choice. The defaults key of each property is its name, so a launch argument
/// (`-layer aboveWindows`) overrides it. A change of value writes it and calls `onChange`; assigning the
/// current value does neither. Unreadable values fall back to the default.
@Observable
final class AppSettings {
    /// The raw value of each case is the defaults key, so it must stay the property's name.
    private enum Key: String {
        case preset
        case avoidsPointer
        case showsTreeAndSnowman
        case sceneScreen
        case corner
        case showsGarland
        case lightPattern
        case lightPalette
        case showsDrift
        case hourlySleigh
        case theme
        case holiday
        case showsSign
        case layer
        case pausesInLowPowerMode
        case pausesOnBattery
        case showsMenuBarIcon
        case showsMenuBarDays
        case usesHotKey
        case hourlyMelody
        case melodyVolume
    }

    @ObservationIgnored private let defaults: UserDefaults
    /// Called after every actual change of any setting.
    @ObservationIgnored var onChange: (() -> Void)?

    var preset: SnowPreset { didSet { save(preset, oldValue, .preset, stored: preset.rawValue) } }
    var avoidsPointer: Bool { didSet { save(avoidsPointer, oldValue, .avoidsPointer, stored: avoidsPointer) } }
    var showsTreeAndSnowman: Bool { didSet { save(showsTreeAndSnowman, oldValue, .showsTreeAndSnowman, stored: showsTreeAndSnowman) } }
    /// The display ID of the screen showing the scene; 0 is the main screen.
    var sceneScreen: UInt32 { didSet { save(sceneScreen, oldValue, .sceneScreen, stored: sceneScreen) } }
    var corner: SceneCorner { didSet { save(corner, oldValue, .corner, stored: corner.rawValue) } }
    var showsGarland: Bool { didSet { save(showsGarland, oldValue, .showsGarland, stored: showsGarland) } }
    var lightPattern: LightPattern { didSet { save(lightPattern, oldValue, .lightPattern, stored: lightPattern.rawValue) } }
    var lightPalette: LightPalette { didSet { save(lightPalette, oldValue, .lightPalette, stored: lightPalette.rawValue) } }
    var showsDrift: Bool { didSet { save(showsDrift, oldValue, .showsDrift, stored: showsDrift) } }
    var hourlySleigh: Bool { didSet { save(hourlySleigh, oldValue, .hourlySleigh, stored: hourlySleigh) } }
    var theme: ThemeID { didSet { save(theme, oldValue, .theme, stored: theme.rawValue) } }
    var holiday: Holiday { didSet { save(holiday, oldValue, .holiday, stored: holiday.rawValue) } }
    var showsSign: Bool { didSet { save(showsSign, oldValue, .showsSign, stored: showsSign) } }
    var layer: OverlayLayer { didSet { save(layer, oldValue, .layer, stored: layer.rawValue) } }
    var pausesInLowPowerMode: Bool { didSet { save(pausesInLowPowerMode, oldValue, .pausesInLowPowerMode, stored: pausesInLowPowerMode) } }
    var pausesOnBattery: Bool { didSet { save(pausesOnBattery, oldValue, .pausesOnBattery, stored: pausesOnBattery) } }
    var showsMenuBarIcon: Bool { didSet { save(showsMenuBarIcon, oldValue, .showsMenuBarIcon, stored: showsMenuBarIcon) } }
    var showsMenuBarDays: Bool { didSet { save(showsMenuBarDays, oldValue, .showsMenuBarDays, stored: showsMenuBarDays) } }
    var usesHotKey: Bool { didSet { save(usesHotKey, oldValue, .usesHotKey, stored: usesHotKey) } }
    var hourlyMelody: Bool { didSet { save(hourlyMelody, oldValue, .hourlyMelody, stored: hourlyMelody) } }
    /// The loudness of the melodies, 0...1.
    var melodyVolume: Double { didSet { save(melodyVolume, oldValue, .melodyVolume, stored: melodyVolume) } }

    /// The choices the scene of every screen follows.
    var sceneOptions: SceneOptions {
        SceneOptions(drawsCharacters: showsTreeAndSnowman, showsSign: showsSign, showsGarland: showsGarland,
                     showsDrift: showsDrift, hourlySleigh: hourlySleigh, avoidsPointer: avoidsPointer,
                     lights: LightSettings(pattern: lightPattern, palette: lightPalette), holiday: holiday, corner: corner,
                     theme: theme)
    }

    /// Reads every value once.
    init(defaults: UserDefaults) {
        self.defaults = defaults
        preset = Self.choice(defaults, .preset, .moderate)
        avoidsPointer = Self.flag(defaults, .avoidsPointer)
        showsTreeAndSnowman = Self.flag(defaults, .showsTreeAndSnowman)
        sceneScreen = defaults.object(forKey: Key.sceneScreen.rawValue) == nil
            ? 0 : UInt32(exactly: defaults.integer(forKey: Key.sceneScreen.rawValue)) ?? 0
        corner = Self.choice(defaults, .corner, .right)
        showsGarland = Self.flag(defaults, .showsGarland)
        lightPattern = Self.choice(defaults, .lightPattern, .twinkle)
        lightPalette = Self.choice(defaults, .lightPalette, .multi)
        showsDrift = Self.flag(defaults, .showsDrift)
        hourlySleigh = Self.flag(defaults, .hourlySleigh)
        theme = Self.choice(defaults, .theme, .classic)
        holiday = Self.choice(defaults, .holiday, .christmas)
        showsSign = Self.flag(defaults, .showsSign)
        layer = Self.choice(defaults, .layer, .behindWindows)
        pausesInLowPowerMode = Self.flag(defaults, .pausesInLowPowerMode)
        pausesOnBattery = defaults.bool(forKey: Key.pausesOnBattery.rawValue)     // off until saved otherwise
        showsMenuBarIcon = Self.flag(defaults, .showsMenuBarIcon)
        showsMenuBarDays = Self.flag(defaults, .showsMenuBarDays)
        usesHotKey = Self.flag(defaults, .usesHotKey)
        hourlyMelody = defaults.bool(forKey: Key.hourlyMelody.rawValue)           // off until saved otherwise
        melodyVolume = Self.level(defaults, .melodyVolume, 0.5)
    }

    /// An enum saved as its raw value; anything else gives `fallback`.
    private static func choice<Value: RawRepresentable<String>>(_ defaults: UserDefaults, _ key: Key,
                                                                _ fallback: Value) -> Value {
        guard let raw = defaults.string(forKey: key.rawValue) else { return fallback }
        return Value(rawValue: raw) ?? fallback
    }

    /// A switch that is on until saved otherwise; `bool(forKey:)` also reads launch arguments such as `NO`.
    private static func flag(_ defaults: UserDefaults, _ key: Key) -> Bool {
        defaults.object(forKey: key.rawValue) == nil ? true : defaults.bool(forKey: key.rawValue)
    }

    /// A level in 0...1 saved as a number, or as text such as the launch argument `0.3`; a value outside is moved to
    /// the nearer end, and anything else, NaN included, gives `fallback`.
    private static func level(_ defaults: UserDefaults, _ key: Key, _ fallback: Double) -> Double {
        let value: Double? = switch defaults.object(forKey: key.rawValue) {
        case let number as NSNumber: number.doubleValue
        case let text as String: Double(text)
        default: nil
        }
        guard let value, !value.isNaN else { return fallback }
        return min(max(value, 0), 1)
    }

    private func save<Value: Equatable>(_ value: Value, _ old: Value, _ key: Key, stored: Any) {
        guard value != old else { return }
        defaults.set(stored, forKey: key.rawValue)
        onChange?()
    }
}
