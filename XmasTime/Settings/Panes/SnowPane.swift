import SwiftUI

/// How much snow falls and whether it moves away from the pointer.
struct SnowPane: View {
    @Bindable var settings: AppSettings
    let appState: AppState

    var body: some View {
        Form {
            if !appState.isRenderingAvailable {
                Section {
                    Label(String(localized: "settings.snow.metalUnavailable",
                                 defaultValue: "This Mac cannot draw the snow: Metal is not available.",
                                 comment: "Settings, Snow: shown at the top when no Metal device exists, so no snow appears"),
                          systemImage: "exclamationmark.triangle")
                }
            }
            Section {
                Slider(value: Binding(get: { settings.preset.sliderPosition }, set: { settings.preset = SnowPreset(sliderPosition: $0) }),
                       in: 0...Double(SnowPreset.allCases.count - 1), step: 1) {
                    Text(String(localized: "settings.snow.intensity", defaultValue: "Intensity",
                                comment: "Settings, Snow: slider of the four snow intensity levels, from light to blizzard"))
                    Text(settings.preset.title)
                } minimumValueLabel: {
                    Text(SnowPreset.light.title)
                } maximumValueLabel: {
                    Text(SnowPreset.blizzard.title)
                }
                .accessibilityValue(settings.preset.title)
                Toggle(String(localized: "settings.snow.avoidsPointer", defaultValue: "Snowflakes avoid the pointer",
                              comment: "Settings, Snow: switch that makes the falling snowflakes move away from the pointer"),
                       isOn: $settings.avoidsPointer)
            }
        }
        .formStyle(.grouped)
    }
}

extension SnowPreset {
    /// The level's stop on the intensity slider: 0 for the lightest, one more for each heavier level.
    var sliderPosition: Double {
        Double(Self.allCases.firstIndex(of: self) ?? 0)
    }

    /// The level at the slider stop nearest to `sliderPosition`.
    init(sliderPosition: Double) {
        let stop = min(max(Int(sliderPosition.rounded()), 0), Self.allCases.count - 1)
        self = Self.allCases[stop]
    }
}
