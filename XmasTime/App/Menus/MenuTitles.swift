import Foundation

/// Titles that more than one menu or pane shows, each written once.
enum MenuTitles {
    static var settings: String {
        String(localized: "menu.settings", defaultValue: "Settings…", comment: "Menu item that opens the settings window")
    }

    static var quit: String {
        String(localized: "menu.quit", defaultValue: "Quit X-mas Time", comment: "Menu bar menu item that quits the app")
    }

    static var showFireworks: String {
        String(localized: "menu.showFireworks", defaultValue: "Show Fireworks",
               comment: "Item of the Dock menu and the menu bar menu that starts the fireworks")
    }

    static var showSleigh: String {
        String(localized: "menu.showSleigh", defaultValue: "Show Sleigh",
               comment: "Item of the Dock menu and the menu bar menu that starts the sleigh flight")
    }
}

extension OverlayLayer {
    var title: String {
        switch self {
        case .behindWindows: String(localized: "menu.layer.behind", defaultValue: "Behind Windows",
                                    comment: "Layer choice: the snow and the scene are drawn behind every window")
        case .aboveWindows: String(localized: "menu.layer.above", defaultValue: "Above Windows",
                                   comment: "Layer choice: the snow and the scene are drawn above every window")
        }
    }
}

extension AutopauseReason {
    /// The first line of both menus while the snow is paused for this reason.
    var menuTitle: String {
        switch self {
        case .screenLocked: String(localized: "pause.screenLocked", defaultValue: "Paused: Screen Locked",
                                   comment: "First line of the Dock and menu bar menus: the snow is paused because the screen is locked")
        case .screensAsleep: String(localized: "pause.screensAsleep", defaultValue: "Paused: Display Asleep",
                                    comment: "First line of the Dock and menu bar menus: the snow is paused because the display sleeps")
        case .heat: String(localized: "pause.heat", defaultValue: "Paused: Mac Is Too Hot",
                           comment: "First line of the Dock and menu bar menus: the snow is paused because the Mac runs too hot")
        case .lowPowerMode: String(localized: "pause.lowPowerMode", defaultValue: "Paused: Low Power Mode",
                                   comment: "First line of the Dock and menu bar menus: the snow is paused in Low Power Mode")
        case .battery: String(localized: "pause.battery", defaultValue: "Paused: On Battery Power",
                              comment: "First line of the Dock and menu bar menus: the snow is paused on battery power")
        case .fullScreen: String(localized: "pause.fullScreen", defaultValue: "Paused: Full-Screen App",
                                 comment: "First line of the Dock and menu bar menus: the snow is paused for a full-screen app")
        }
    }
}
