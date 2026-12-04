import Foundation

/// What the user chose for the scene of every screen, handed to each view as one value.
nonisolated struct SceneOptions: Equatable {
    var drawsCharacters = true
    var showsSign = true
    var showsGarland = true
    var showsDrift = true
    var hourlySleigh = true
    var avoidsPointer = true
    /// The pattern and the palette; the flare's boost stays the director's.
    var lights = LightSettings()
    var holiday: Holiday = .christmas
    var corner: SceneCorner = .right
    /// The look of the figures and the flakes.
    var theme: ThemeID = .classic
    /// Whether the figures fade while the pointer is over them; the overlay turns it on exactly while the chosen layer is
    /// above windows.
    var fadesUnderPointer = false
    /// Whether the system asks for reduced motion: the garland hangs still, the pointer moves no flake, no span and not
    /// the snowman's gaze (the figures still fade under it), and the sleigh, the fireworks and the star flare stay away.
    /// The overlay sets it from the system's setting.
    var reducesMotion = false
}
