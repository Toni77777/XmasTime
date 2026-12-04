import SwiftUI

/// Where the overlay sits and the app's own options.
struct GeneralPane: View {
    @Bindable var settings: AppSettings
    let appState: AppState
    let launchAtLogin: LaunchAtLogin

    var body: some View {
        Form {
            Picker(String(localized: "settings.general.layer", defaultValue: "Layer",
                          comment: "Settings, General: picker of whether the snow is drawn behind or above the windows"),
                   selection: $settings.layer) {
                ForEach(OverlayLayer.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            Toggle(String(localized: "settings.general.pauseLowPower", defaultValue: "Pause in Low Power Mode",
                          comment: "Settings, General: switch that hides the snow while the Mac is in Low Power Mode"),
                   isOn: $settings.pausesInLowPowerMode)
            Toggle(String(localized: "settings.general.pauseOnBattery", defaultValue: "Pause on battery power",
                          comment: "Settings, General: switch that hides the snow while the Mac runs on battery power"),
                   isOn: $settings.pausesOnBattery)
            Toggle(String(localized: "settings.general.menuBarIcon", defaultValue: "Menu bar icon",
                          comment: "Settings, General: switch that shows the snowflake in the menu bar"),
                   isOn: $settings.showsMenuBarIcon)
            Toggle(String(localized: "settings.general.menuBarDays", defaultValue: "Day count in the menu bar",
                          comment: "Settings, General: switch that shows the days left beside the menu bar snowflake"),
                   isOn: $settings.showsMenuBarDays)
                .disabled(!settings.showsMenuBarIcon)
            Toggle(String(localized: "settings.general.hotKey", defaultValue: "Keyboard shortcut ⌃⌥⌘S",
                          comment: "Settings, General: switch for the shortcut that switches the snow on and off from any app"),
                   isOn: $settings.usesHotKey)
            if appState.hotKeyStatus == .taken {
                Label(String(localized: "settings.general.hotKeyTaken", defaultValue: "Another app already uses this shortcut.",
                             comment: "Settings, General: shown under the shortcut switch when the system refused the shortcut"),
                      systemImage: "exclamationmark.triangle")
            }
            Toggle(String(localized: "settings.general.openAtLogin", defaultValue: "Open at login",
                          comment: "Settings, General: switch that opens the app when the user logs in"),
                   isOn: Binding(get: { launchAtLogin.isOn }, set: { launchAtLogin.set($0) }))
            if let problem = launchAtLogin.problem {
                Text(problem).foregroundStyle(.secondary)
            }
            if launchAtLogin.needsApproval {
                Button(String(localized: "settings.general.openLoginItems", defaultValue: "Open Login Items Settings…",
                              comment: "Settings, General: button that opens Login Items in System Settings")) {
                    launchAtLogin.openLoginItems()
                }
            }
        }
        .formStyle(.grouped)
        .onAppear { launchAtLogin.refresh() }
    }
}
