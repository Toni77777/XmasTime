import SwiftUI

/// What stands in the scene, where, and the shows that can be started from here.
struct ScenePane: View {
    @Bindable var settings: AppSettings
    let appState: AppState
    let actions: SettingsActions

    var body: some View {
        Form {
            Section {
                Toggle(String(localized: "settings.scene.treeAndSnowman", defaultValue: "Tree and snowman",
                              comment: "Settings, Scene: switch that shows the tree, the snowman and the sign"),
                       isOn: $settings.showsTreeAndSnowman)
                Picker(String(localized: "settings.scene.screen", defaultValue: "Screen",
                              comment: "Settings, Scene: picker of the screen the scene stands on"),
                       selection: $settings.sceneScreen) {
                    ForEach(ScreenChoices.list(connected: ScreenChoices.connected(), saved: settings.sceneScreen)) {
                        Text($0.name).tag($0.id)
                    }
                }
                Picker(String(localized: "settings.scene.corner", defaultValue: "Corner",
                              comment: "Settings, Scene: picker of the bottom corner the scene stands in"),
                       selection: $settings.corner) {
                    ForEach(SceneCorner.allCases, id: \.self) { Text($0.title).tag($0) }
                }
            }
            Section {
                Toggle(String(localized: "settings.scene.garland", defaultValue: "Garland",
                              comment: "Settings, Scene: switch that hangs the garland of lights along the top"),
                       isOn: $settings.showsGarland)
                Picker(String(localized: "settings.scene.lights", defaultValue: "Lights",
                              comment: "Settings, Scene: picker of how the garland and tree lights blink"),
                       selection: $settings.lightPattern) {
                    ForEach(LightPattern.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                Picker(String(localized: "settings.scene.palette", defaultValue: "Colors",
                              comment: "Settings, Scene: picker of the colors of the garland and tree lights"),
                       selection: $settings.lightPalette) {
                    ForEach(LightPalette.allCases, id: \.self) { Text($0.title).tag($0) }
                }
            }
            Section {
                Toggle(String(localized: "settings.scene.drift", defaultValue: "Snowdrift",
                              comment: "Settings, Scene: switch that lets the snow collect along the bottom of the screen"),
                       isOn: $settings.showsDrift)
                Toggle(String(localized: "settings.scene.hourlySleigh", defaultValue: "Sleigh every hour",
                              comment: "Settings, Scene: switch that sends the sleigh across the screen at every full hour"),
                       isOn: $settings.hourlySleigh)
            }
            Section {
                Picker(String(localized: "settings.scene.theme", defaultValue: "Theme",
                              comment: "Settings, Scene: picker of the look of the tree, snowman, sign, gifts, bulbs and snowflakes"),
                       selection: $settings.theme) {
                    ForEach(ThemeID.allCases, id: \.self) { Text($0.title).tag($0) }
                }
            }
            Section {
                HStack {
                    Button(MenuTitles.showFireworks,
                           action: actions.showFireworks)
                    Button(MenuTitles.showSleigh,
                           action: actions.showSleigh)
                }
                .disabled(!appState.canPlayShows)
            }
        }
        .formStyle(.grouped)
    }
}

private extension SceneCorner {
    var title: String {
        switch self {
        case .right: String(localized: "settings.scene.corner.right", defaultValue: "Right",
                            comment: "Settings, Scene: the scene stands in the bottom right corner")
        case .left: String(localized: "settings.scene.corner.left", defaultValue: "Left",
                           comment: "Settings, Scene: the scene stands in the bottom left corner")
        }
    }
}

private extension ThemeID {
    var title: String {
        switch self {
        case .classic: String(localized: "settings.theme.classic", defaultValue: "Classic",
                              comment: "Name of the default theme: green tree, red scarf, wooden sign")
        case .frost: String(localized: "settings.theme.frost", defaultValue: "Frost",
                            comment: "Name of the theme in ice and blue")
        }
    }
}

private extension LightPattern {
    var title: String {
        switch self {
        case .twinkle: String(localized: "settings.lights.twinkle", defaultValue: "Twinkle",
                              comment: "Light pattern: each bulb blinks on its own")
        case .wave: String(localized: "settings.lights.wave", defaultValue: "Wave",
                           comment: "Light pattern: brightness rolls along the garland")
        case .chase: String(localized: "settings.lights.chase", defaultValue: "Chase",
                            comment: "Light pattern: lit bulbs run along the garland")
        case .steady: String(localized: "settings.lights.steady", defaultValue: "Steady",
                             comment: "Light pattern: every bulb stays lit")
        }
    }
}

private extension LightPalette {
    var title: String {
        switch self {
        case .multi: String(localized: "settings.palette.multi", defaultValue: "Multicolor",
                            comment: "Light colors: red, yellow, green, blue and pink bulbs")
        case .warm: String(localized: "settings.palette.warm", defaultValue: "Warm White",
                           comment: "Light colors: every bulb warm white")
        case .candy: String(localized: "settings.palette.candy", defaultValue: "Candy Cane",
                            comment: "Light colors: red and white bulbs")
        }
    }
}
