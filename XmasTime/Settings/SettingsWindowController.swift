import AppKit
import SwiftUI

/// The panes of the settings window, in toolbar order.
enum SettingsTab: Int, CaseIterable {
    case snow
    case scene
    case countdown
    case sound
    case general
    case about

    var title: String {
        switch self {
        case .snow: String(localized: "settings.tab.snow", defaultValue: "Snow",
                           comment: "Settings window tab with the snow intensity and the pointer")
        case .scene: String(localized: "settings.tab.scene", defaultValue: "Scene",
                            comment: "Settings window tab with the tree, the snowman, the garland and the drift")
        case .countdown: String(localized: "settings.tab.countdown", defaultValue: "Countdown",
                                comment: "Settings window tab with the holiday the sign counts down to")
        case .sound: String(localized: "settings.tab.sound", defaultValue: "Sound",
                            comment: "Settings window tab with the hourly melody and its volume")
        case .general: String(localized: "settings.tab.general", defaultValue: "General",
                              comment: "Settings window tab with the layer and the app's own options")
        case .about: String(localized: "settings.tab.about", defaultValue: "About",
                            comment: "Settings window tab with the app's version and source code link")
        }
    }

    /// The SF Symbol on the tab.
    var symbol: String {
        switch self {
        case .snow: "snowflake"
        case .scene: "tree"
        case .countdown: "calendar"
        case .sound: "speaker.wave.2"
        case .general: "gearshape"
        case .about: "info.circle"
        }
    }
}

/// What the settings window can start besides changing a setting.
struct SettingsActions {
    var showFireworks: () -> Void = {}
    var showSleigh: () -> Void = {}
    var playMelody: () -> Void = {}
}

/// The one settings window: a toolbar tab for each pane, each pane a SwiftUI form bound to the settings.
final class SettingsWindowController: NSWindowController {
    private static let paneWidth: CGFloat = 460
    private let tabs: NSTabViewController
    private var hasBeenShown = false

    init(settings: AppSettings, appState: AppState, actions: SettingsActions, launchAtLogin: LaunchAtLogin) {
        let tabs = NSTabViewController()
        tabs.tabStyle = .toolbar
        SettingsTab.allCases.forEach { tab in
            let item = switch tab {
            case .snow: Self.item(tab, SnowPane(settings: settings, appState: appState))
            case .scene: Self.item(tab, ScenePane(settings: settings, appState: appState, actions: actions))
            case .countdown: Self.item(tab, CountdownPane(settings: settings))
            case .sound: Self.item(tab, SoundPane(settings: settings, actions: actions))
            case .general: Self.item(tab, GeneralPane(settings: settings, appState: appState, launchAtLogin: launchAtLogin))
            case .about: Self.item(tab, AboutPane())
            }
            tabs.addTabViewItem(item)
        }
        let window = NSWindow(contentViewController: tabs)
        window.styleMask.remove(.resizable)
        window.toolbarStyle = .preference
        window.isReleasedWhenClosed = false
        self.tabs = tabs
        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    var tabTitles: [String] {
        tabs.tabViewItems.map(\.label)
    }

    var selectedTab: SettingsTab {
        SettingsTab(rawValue: tabs.selectedTabViewItemIndex) ?? .snow
    }

    /// Brings the one window to the front, on `tab` when given, activating the app; never makes a second window.
    func show(_ tab: SettingsTab? = nil) {
        if let tab { tabs.selectedTabViewItemIndex = tab.rawValue }
        if !hasBeenShown {
            window?.center()
            hasBeenShown = true
        }
        NSApp.activate()
        showWindow(nil)
    }

    private static func item(_ tab: SettingsTab, _ pane: some View) -> NSTabViewItem {
        let host = NSHostingController(rootView: pane.frame(width: paneWidth))
        host.sizingOptions = [.preferredContentSize]
        host.title = tab.title
        let item = NSTabViewItem(viewController: host)
        item.label = tab.title
        item.image = NSImage(systemSymbolName: tab.symbol, accessibilityDescription: nil)
        return item
    }
}
