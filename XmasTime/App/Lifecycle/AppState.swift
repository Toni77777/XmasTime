import Foundation
import Observation

/// Runtime state only; nothing is saved.
@Observable
final class AppState {
    /// Starts true on every launch; the on/off choice is not persisted.
    private(set) var isEnabled = true
    var isRenderingAvailable = true
    /// Whether ⌃⌥⌘S works now; the General pane says when it is taken.
    var hotKeyStatus = HotKeyStatus.off
    /// Called after every actual change of `isEnabled`.
    var onEnabledChange: ((Bool) -> Void)?
    /// Why switched-on snow is not shown, as the overlay reports it; nil while it is shown or switched off.
    var pauseReason: AutopauseReason?
    /// Whether the system asks for reduced motion, which keeps the fireworks and the sleigh away.
    var reducesMotion = false

    /// The fireworks and the sleigh are drawn only while the snow is on, not paused, Metal can draw it and motion is
    /// not reduced.
    var canPlayShows: Bool {
        isEnabled && isRenderingAvailable && pauseReason == nil && !reducesMotion
    }

    init() {}

    func toggle() {
        setEnabled(!isEnabled)
    }

    func setEnabled(_ enabled: Bool) {
        guard enabled != isEnabled else { return }
        isEnabled = enabled
        onEnabledChange?(enabled)
    }
}
