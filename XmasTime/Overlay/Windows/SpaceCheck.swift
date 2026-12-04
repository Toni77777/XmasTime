import AppKit

/// How the overlay tells whether a window's screen shows the window's Space or a full-screen app's. A hidden default
/// picks the check, e.g. `open -n XmasTime.app --args -spaceCheck windowList`.
enum SpaceCheck: String {
    /// `NSWindow.isOnActiveSpace`.
    case activeSpace
    /// The window server's on-screen flag of the overlay's own window, the only window it asks about.
    case windowList
    /// Always on the current Space: no screen rests, so a full-screen app never pauses the snow.
    case everywhere
    /// Never on the current Space: every screen rests, for measuring.
    case simulatedFullScreen

    static let defaultsKey = "spaceCheck"
    /// `everywhere` in the hosted test run, so no test depends on what the Mac's screens show; otherwise the hidden
    /// default's check.
    static let standard: SpaceCheck = AppEnvironment.isRunningTests ? .everywhere : SpaceCheck(defaults: .standard)

    /// The check the hidden default names; `activeSpace` when it is unset or names none.
    init(defaults: UserDefaults) {
        self = defaults.string(forKey: Self.defaultsKey).flatMap(Self.init(rawValue:)) ?? .activeSpace
    }

    /// Whether `window`'s screen shows the Space the window is on rather than a full-screen app's.
    func showsOnCurrentSpace(_ window: NSWindow) -> Bool {
        switch self {
        case .activeSpace: window.isOnActiveSpace
        case .windowList: Self.isOnScreen(window)
        case .everywhere: true
        case .simulatedFullScreen: false
        }
    }

    /// The window server's entry for `window` alone, asked for by its own number; nil for a window the server does not
    /// know.
    static func windowInfo(_ window: NSWindow) -> [String: Any]? {
        guard let number = CGWindowID(exactly: window.windowNumber), number != kCGNullWindowID else { return nil }
        let info = CGWindowListCopyWindowInfo(.optionIncludingWindow, number) as? [[String: Any]]
        return info?.first
    }

    /// `kCGWindowIsOnscreen` of `window`'s own entry; false for a window the server does not know.
    private static func isOnScreen(_ window: NSWindow) -> Bool {
        windowInfo(window)?[kCGWindowIsOnscreen as String] as? Bool ?? false
    }
}
