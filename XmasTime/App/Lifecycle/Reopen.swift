import AppKit

/// Who asked the app to open again.
enum ReopenSource {
    case dock
    case other

    /// The sender of the current reopen Apple event (`keySenderPIDAttr`): the Dock (`com.apple.dock`) or not;
    /// `.dock` when it cannot be read.
    static func current() -> ReopenSource {
        guard let event = NSAppleEventManager.shared().currentAppleEvent,
              let descriptor = event.attributeDescriptor(forKeyword: keySenderPIDAttr), descriptor.int32Value > 0
        else { return .dock }
        let sender = NSRunningApplication(processIdentifier: pid_t(descriptor.int32Value))
        return sender?.bundleIdentifier == "com.apple.dock" ? .dock : .other
    }
}

enum ReopenAction: Equatable {
    case toggle
    case switchOn
    case openSettings
}

/// A Dock click toggles the snow. Opening the app again from anywhere else switches the snow on when it is off, and
/// otherwise opens the settings window.
enum ReopenRule {
    static func action(source: ReopenSource, isEnabled: Bool) -> ReopenAction {
        switch source {
        case .dock: .toggle
        case .other: isEnabled ? .openSettings : .switchOn
        }
    }
}
