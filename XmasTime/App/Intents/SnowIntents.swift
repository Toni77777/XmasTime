import AppIntents
import Foundation

/// The snow intensity levels as Shortcuts shows them; each raw value is the matching `SnowPreset`'s.
nonisolated enum SnowIntensity: String, AppEnum {
    case light
    case moderate
    case heavy
    case blizzard

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Snow Intensity"
    static let caseDisplayRepresentations: [SnowIntensity: DisplayRepresentation] = [
        .light: "Light",
        .moderate: "Moderate",
        .heavy: "Heavy",
        .blizzard: "Blizzard"
    ]
}

/// What a Shortcuts action asks the app to do.
enum SnowCommand: Equatable {
    case turnOn
    case turnOff
    case toggle
    case setIntensity(SnowIntensity)
}

/// What the intents act on; registered once with AppDependencyManager.shared by XmasTimeMain.main().
final class SnowControls {
    /// A Shortcut run while the app is quit launches it, which switches the snow on; a toggle this soon after the
    /// controls were made switches it on too, so "Toggle Snow" run on a quit app ends with snow.
    private static let launchWindow: TimeInterval = 2
    private let appState: AppState
    private let settings: AppSettings
    private let clock: () -> TimeInterval
    private let createdAt: TimeInterval

    init(appState: AppState, settings: AppSettings, clock: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
        self.appState = appState
        self.settings = settings
        self.clock = clock
        createdAt = clock()
    }

    func run(_ command: SnowCommand) {
        switch command {
        case .turnOn: appState.setEnabled(true)
        case .turnOff: appState.setEnabled(false)
        case .toggle:
            if clock() - createdAt < Self.launchWindow {
                appState.setEnabled(true)
            } else {
                appState.toggle()
            }
        case .setIntensity(let intensity):
            if let preset = SnowPreset(rawValue: intensity.rawValue) { settings.preset = preset }
        }
    }
}

// The intents are nonisolated without the keyword: a type that conforms to AppIntent, a Sendable protocol, is
// kept off the main actor, and `nonisolated` on the type is refused for its property-wrapped stored properties.
// Only `perform()` runs on the main actor, where the controls live.
struct TurnSnowOnIntent: AppIntent {
    static let title: LocalizedStringResource = "Turn Snow On"
    @Dependency private var controls: SnowControls

    @MainActor func perform() async throws -> some IntentResult {
        controls.run(.turnOn)
        return .result()
    }
}

struct TurnSnowOffIntent: AppIntent {
    static let title: LocalizedStringResource = "Turn Snow Off"
    @Dependency private var controls: SnowControls

    @MainActor func perform() async throws -> some IntentResult {
        controls.run(.turnOff)
        return .result()
    }
}

struct ToggleSnowIntent: AppIntent {
    static let title: LocalizedStringResource = "Toggle Snow"
    @Dependency private var controls: SnowControls

    @MainActor func perform() async throws -> some IntentResult {
        controls.run(.toggle)
        return .result()
    }
}

struct SetSnowIntensityIntent: AppIntent {
    static let title: LocalizedStringResource = "Set Snow Intensity"
    static var parameterSummary: some ParameterSummary {
        Summary("Set snow intensity to \(\.$intensity)")
    }

    @Parameter(title: "Intensity") var intensity: SnowIntensity
    @Dependency private var controls: SnowControls

    @MainActor func perform() async throws -> some IntentResult {
        controls.run(.setIntensity(intensity))
        return .result()
    }
}
