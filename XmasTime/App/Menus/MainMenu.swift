import AppKit

/// The menus in the menu bar while the app is active, built in code.
enum MainMenu {
    /// The app menu (About, Settings…, Hide, Hide Others, Show All, Quit) and a Window menu (Minimize, Close).
    /// About and Settings… go to `target`'s showAbout(_:) and showSettings(_:); the rest to the responder chain.
    static func make(target: MainMenuActions) -> NSMenu {
        let about = NSMenuItem(title: String(localized: "mainMenu.about", defaultValue: "About X-mas Time",
                                             comment: "App menu item that opens the settings window on its About tab"),
                               action: #selector(MainMenuActions.showAbout(_:)), keyEquivalent: "")
        about.target = target
        let settings = NSMenuItem(title: MenuTitles.settings,
                                  action: #selector(MainMenuActions.showSettings(_:)), keyEquivalent: ",")
        settings.target = target
        let hide = NSMenuItem(title: String(localized: "mainMenu.hide", defaultValue: "Hide X-mas Time",
                                            comment: "App menu item that hides the app's windows"),
                              action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = NSMenuItem(title: String(localized: "mainMenu.hideOthers", defaultValue: "Hide Others",
                                                  comment: "App menu item that hides every other app"),
                                    action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        let showAll = NSMenuItem(title: String(localized: "mainMenu.showAll", defaultValue: "Show All",
                                               comment: "App menu item that shows every hidden app again"),
                                 action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        let quit = NSMenuItem(title: MenuTitles.quit,
                              action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let minimize = NSMenuItem(title: String(localized: "mainMenu.minimize", defaultValue: "Minimize",
                                                comment: "Window menu item that minimizes the front window into the Dock"),
                                  action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        let close = NSMenuItem(title: String(localized: "mainMenu.close", defaultValue: "Close",
                                             comment: "Window menu item that closes the front window"),
                               action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        let windowTitle = String(localized: "mainMenu.window", defaultValue: "Window",
                                 comment: "Title of the menu bar menu that handles the app's windows")

        let menu = NSMenu()
        [(NSMenu(), [about, .separator(), settings, .separator(), hide, hideOthers, showAll, .separator(), quit]),
         (NSMenu(title: windowTitle), [minimize, close])].forEach { submenu, items in
            items.forEach(submenu.addItem)
            let parent = NSMenuItem(title: submenu.title, action: nil, keyEquivalent: "")
            parent.submenu = submenu
            menu.addItem(parent)
        }
        return menu
    }
}
