import AppKit

/// Where the overlay sits relative to ordinary app windows.
enum OverlayLayer: String, CaseIterable, Equatable {
    case behindWindows
    case aboveWindows

    var windowLevel: NSWindow.Level {
        switch self {
        case .behindWindows: NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)
        case .aboveWindows: .floating
        }
    }
}
