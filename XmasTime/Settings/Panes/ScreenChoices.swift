import AppKit

/// One entry of the scene screen picker.
struct ScreenChoice: Equatable, Identifiable {
    /// The display ID; 0 for "Main screen".
    var id: UInt32
    var name: String
}

/// The screens the scene can be put on.
enum ScreenChoices {
    /// "Main screen" first, then the connected screens in order; a saved screen that is not connected is listed last
    /// as "Disconnected screen", so the picker always has its selection.
    static func list(connected: [(id: UInt32, name: String)], saved: UInt32) -> [ScreenChoice] {
        let main = String(localized: "settings.scene.mainScreen", defaultValue: "Main screen",
                          comment: "Scene screen picker: the screen with the menu bar, whichever it is")
        var choices = [ScreenChoice(id: 0, name: main)] + connected.map { ScreenChoice(id: $0.id, name: $0.name) }
        if saved != 0, !connected.contains(where: { $0.id == saved }) {
            let disconnected = String(localized: "settings.scene.disconnectedScreen", defaultValue: "Disconnected screen",
                                      comment: "Scene screen picker: the chosen screen, which is not connected now")
            choices.append(ScreenChoice(id: saved, name: disconnected))
        }
        return choices
    }

    /// The connected screens, the one with the menu bar first, by display ID and name.
    static func connected() -> [(id: UInt32, name: String)] {
        NSScreen.screens.map { (id: ScreenGeometry.displayID(of: $0), name: $0.localizedName) }
    }
}
