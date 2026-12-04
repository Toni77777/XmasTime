import SwiftUI

/// What the About pane says about the app.
enum AboutInfo {
    static let sourceURL = URL(string: "https://github.com/Toni77777/XmasTime")!

    static func versionLine(shortVersion: String, build: String) -> String {
        String(localized: "settings.about.version", defaultValue: "Version \(shortVersion) (\(build))",
               comment: "Settings, About: the app's version, then its build number in parentheses")
    }
}

/// The icon, the name, the version, the license and a link to the source code.
struct AboutPane: View {
    private let icon = DockIcon.appIcon()

    var body: some View {
        Form {
            VStack(spacing: 8) {
                Image(nsImage: icon).resizable().interpolation(.high).frame(width: 64, height: 64)
                Text(Self.info("CFBundleDisplayName")).font(.title2.bold())
                Text(AboutInfo.versionLine(shortVersion: Self.info("CFBundleShortVersionString"),
                                           build: Self.info("CFBundleVersion")))
                    .foregroundStyle(.secondary)
                Text(String(localized: "settings.about.license", defaultValue: "Free and open source under the MIT License.",
                            comment: "Settings, About: the license the app is published under"))
                    .multilineTextAlignment(.center)
                Link(String(localized: "settings.about.source", defaultValue: "Source code on GitHub",
                            comment: "Settings, About: link that opens the app's source code repository in the browser"),
                     destination: AboutInfo.sourceURL)
            }
            .frame(maxWidth: .infinity)
        }
        .formStyle(.grouped)
    }

    /// A value from the app's Info.plist, localized when the bundle localizes it.
    private static func info(_ key: String) -> String {
        Bundle.main.object(forInfoDictionaryKey: key) as? String ?? ""
    }
}
