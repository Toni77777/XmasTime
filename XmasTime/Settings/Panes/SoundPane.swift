import SwiftUI

/// The melody on every full hour, how loud it plays, and a button that plays one now.
struct SoundPane: View {
    @Bindable var settings: AppSettings
    let actions: SettingsActions

    var body: some View {
        Form {
            Section {
                Toggle(String(localized: "settings.sound.hourlyMelody", defaultValue: "Play a melody every hour",
                              comment: "Settings, Sound: switch for a short Christmas tune on every full hour"),
                       isOn: $settings.hourlyMelody)
                Slider(value: $settings.melodyVolume, in: 0...1) {
                    Text(String(localized: "settings.sound.volume", defaultValue: "Volume",
                                comment: "Settings, Sound: slider for the melody's loudness"))
                } minimumValueLabel: {
                    Image(systemName: "speaker.fill")
                } maximumValueLabel: {
                    Image(systemName: "speaker.wave.3.fill")
                }
                Button(String(localized: "settings.sound.playMelody", defaultValue: "Play Melody",
                              comment: "Settings, Sound: button that plays a melody now")) {
                    actions.playMelody()
                }
            } footer: {
                Text(String(localized: "settings.sound.footer", defaultValue: "Plays on the hour while the snow is shown.",
                            comment: "Settings, Sound: note under the pane's controls"))
            }
        }
        .formStyle(.grouped)
    }
}
