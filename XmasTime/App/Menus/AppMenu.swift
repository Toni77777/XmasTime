import AppKit

enum MenuPlace {
    case dock
    case statusBar
}

/// What the menus show.
struct MenuState: Equatable {
    var isEnabled: Bool
    var preset: SnowPreset
    var showsTreeAndSnowman: Bool
    var layer: OverlayLayer
    var canPlayShows: Bool
    /// Why switched-on snow is paused; while set, both menus start with it.
    var pauseLine: String?
}

enum AppMenu {
    /// A fresh menu for the Dock or for the menu bar icon; every item's action goes to `target`, except Quit. While
    /// the snow is paused it starts with a disabled line that says why.
    static func make(for place: MenuPlace, state: MenuState, target: SnowMenuActions) -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        if let pauseLine = state.pauseLine {
            let line = NSMenuItem(title: pauseLine, action: nil, keyEquivalent: "")
            line.isEnabled = false
            menu.addItem(line)
            menu.addItem(.separator())
        }
        let switchTitle = state.isEnabled
            ? String(localized: "menu.turnSnowOff", defaultValue: "Turn Snow Off",
                     comment: "Menu item that switches the snow off")
            : String(localized: "menu.turnSnowOn", defaultValue: "Turn Snow On",
                     comment: "Menu item that switches the snow on")
        menu.addItem(item(switchTitle, #selector(SnowMenuActions.toggleSnow(_:)), target))
        menu.addItem(.separator())

        let intensity = String(localized: "menu.snowIntensity", defaultValue: "Snow Intensity",
                               comment: "Item of the Dock menu and the menu bar menu that opens the list of snow intensity levels")
        let presets = SnowPreset.allCases.map { (title: $0.title, value: $0.rawValue, isSelected: $0 == state.preset) }
        menu.addItem(parent(intensity, choices: presets,
                            action: #selector(SnowMenuActions.choosePreset(_:)), target: target))

        let tree = item(String(localized: "menu.treeAndSnowman", defaultValue: "Snowman and Tree",
                               comment: "Item of the Dock menu and the menu bar menu that shows or hides the tree and the snowman"),
                        #selector(SnowMenuActions.toggleTreeAndSnowman(_:)), target)
        tree.state = state.showsTreeAndSnowman ? .on : .off
        menu.addItem(tree)

        let layer = String(localized: "menu.layer", defaultValue: "Layer",
                           comment: "Item of the Dock menu and the menu bar menu that opens the layer choice")
        let layers = OverlayLayer.allCases.map { (title: $0.title, value: $0.rawValue, isSelected: $0 == state.layer) }
        menu.addItem(parent(layer, choices: layers,
                            action: #selector(SnowMenuActions.chooseLayer(_:)), target: target))
        menu.addItem(.separator())

        let shows = [(MenuTitles.showFireworks, #selector(SnowMenuActions.showFireworks(_:))),
                     (MenuTitles.showSleigh, #selector(SnowMenuActions.showSleigh(_:)))]
        shows.forEach { title, action in
            let entry = item(title, action, target)
            entry.isEnabled = state.canPlayShows
            menu.addItem(entry)
        }
        menu.addItem(.separator())
        menu.addItem(item(MenuTitles.settings, #selector(SnowMenuActions.showSettings(_:)), target))

        if place == .statusBar {
            menu.addItem(.separator())
            menu.addItem(NSMenuItem(title: MenuTitles.quit, action: #selector(NSApplication.terminate(_:)), keyEquivalent: ""))
        }
        return menu
    }

    /// An item that opens a submenu with one radio item per choice; the choice's raw value travels as the represented object.
    private static func parent(_ title: String, choices: [(title: String, value: String, isSelected: Bool)], action: Selector,
                               target: SnowMenuActions) -> NSMenuItem {
        let submenu = NSMenu()
        choices.forEach { choice in
            let entry = item(choice.title, action, target)
            entry.representedObject = choice.value
            entry.state = choice.isSelected ? .on : .off
            submenu.addItem(entry)
        }
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        parent.submenu = submenu
        return parent
    }

    private static func item(_ title: String, _ action: Selector, _ target: SnowMenuActions) -> NSMenuItem {
        let entry = NSMenuItem(title: title, action: action, keyEquivalent: "")
        entry.target = target
        return entry
    }
}
