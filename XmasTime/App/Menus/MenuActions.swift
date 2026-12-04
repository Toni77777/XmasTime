import AppKit

/// What the Dock menu and the menu bar menu send.
@objc protocol SnowMenuActions: AnyObject {
    func toggleSnow(_ sender: Any?)
    func choosePreset(_ sender: NSMenuItem)
    func toggleTreeAndSnowman(_ sender: Any?)
    func chooseLayer(_ sender: NSMenuItem)
    func showFireworks(_ sender: Any?)
    func showSleigh(_ sender: Any?)
    func showSettings(_ sender: Any?)
}

/// What the app menu sends besides the responder chain's actions.
@objc protocol MainMenuActions: AnyObject {
    func showAbout(_ sender: Any?)
    func showSettings(_ sender: Any?)
}
