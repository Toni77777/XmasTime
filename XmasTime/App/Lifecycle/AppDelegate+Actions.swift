import AppKit

/// The actions of the Dock menu, the menu bar menu and the main menu.
extension AppDelegate {
    @objc func choosePreset(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let preset = SnowPreset(rawValue: raw) else { return }
        settings.preset = preset
    }

    @objc func chooseLayer(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let layer = OverlayLayer(rawValue: raw) else { return }
        settings.layer = layer
    }

    @objc func toggleTreeAndSnowman(_ sender: Any?) {
        settings.showsTreeAndSnowman.toggle()
    }

    @objc func toggleSnow(_ sender: Any?) {
        appState.toggle()
    }

    /// A show started from a menu lifts the overlay above windows while it plays, so the click is seen to work.
    @objc func showFireworks(_ sender: Any?) {
        overlay?.play(.fireworks(duration: SceneEvents.menuFireworks), lift: true)
    }

    @objc func showSleigh(_ sender: Any?) {
        overlay?.play(.sleigh, lift: true)
    }

    @objc func showSettings(_ sender: Any?) {
        settingsWindow.show()
    }

    @objc func showAbout(_ sender: Any?) {
        settingsWindow.show(.about)
    }
}

extension AppDelegate: SnowMenuActions, MainMenuActions {}
