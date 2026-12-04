import SwiftUI

/// The holiday the scene counts down to, and the sign that shows the count.
struct CountdownPane: View {
    @Bindable var settings: AppSettings

    var body: some View {
        Form {
            Picker(String(localized: "settings.countdown.holiday", defaultValue: "Holiday",
                          comment: "Settings, Countdown: picker of the holiday the countdown and the sign aim at"),
                   selection: $settings.holiday) {
                ForEach(Holiday.allCases, id: \.self) { Text($0.title(locale: DisplayLocale.app)).tag($0) }
            }
            Toggle(String(localized: "settings.countdown.sign", defaultValue: "Sign with the countdown",
                          comment: "Settings, Countdown: switch that shows the sign with the days left next to the tree"),
                   isOn: $settings.showsSign)
        }
        .formStyle(.grouped)
    }
}
