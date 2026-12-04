import AppIntents
import AppKit

/// Starts the app from AppKit, with its delegate and a main menu built in code.
@main
enum XmasTimeMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        let controls = SnowControls(appState: delegate.appState, settings: delegate.settings)
        AppDependencyManager.shared.add(dependency: controls)
        app.delegate = delegate
        let menu = MainMenu.make(target: delegate)
        app.mainMenu = menu
        app.windowsMenu = menu.items.last?.submenu
        // The application holds its delegate weakly.
        withExtendedLifetime(delegate) { app.run() }
    }
}
