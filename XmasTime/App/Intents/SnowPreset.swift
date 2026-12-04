import Foundation

/// The four snow intensity levels the user can pick from the Dock menu or the menu bar menu.
enum SnowPreset: String, CaseIterable, Equatable {
    case light
    case moderate
    case heavy
    case blizzard

    var parameters: SnowParameters {
        switch self {
        case .light: .light
        case .moderate: .moderate
        case .heavy: .heavy
        case .blizzard: .blizzard
        }
    }

    var title: String {
        switch self {
        case .light: String(localized: "preset.light", defaultValue: "Light",
                            comment: "Snow intensity level, the lightest of four")
        case .moderate: String(localized: "preset.moderate", defaultValue: "Moderate",
                               comment: "Snow intensity level, the second lightest of four")
        case .heavy: String(localized: "preset.heavy", defaultValue: "Heavy",
                            comment: "Snow intensity level, the second heaviest of four")
        case .blizzard: String(localized: "preset.blizzard", defaultValue: "Blizzard",
                               comment: "Snow intensity level, the heaviest of four")
        }
    }
}
