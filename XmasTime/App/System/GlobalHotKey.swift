import Carbon.HIToolbox

/// Whether the global shortcut works now.
enum HotKeyStatus: Equatable {
    case off
    case active
    /// Registration failed: another app holds the combination, or the system refused it.
    case taken
}

/// Registers one system-wide key combination at a time.
protocol HotKeyRegistering: AnyObject {
    /// True when the combination is now registered; `onPress` runs on the main actor for each press.
    func register(keyCode: UInt32, modifiers: UInt32, onPress: @escaping () -> Void) -> Bool
    func unregister()
}

/// Registers through Carbon, which needs no permission and works in the sandbox. The exclusive option makes a
/// combination another app already holds fail instead of being shared. Owns the hot key and its event handler,
/// and releases both when released.
final class CarbonHotKeyRegistrar: HotKeyRegistering {
    /// 'XmTm', marking the app's own hot keys.
    private static let signature: OSType = 0x586D_546D
    /// Each registration gets its own ID, so a handler passes on only its own key.
    private static var lastID: UInt32 = 0
    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private var hotKeyID = EventHotKeyID()
    private var onPress: (() -> Void)?

    init() {}

    isolated deinit {
        unregister()
    }

    func register(keyCode: UInt32, modifiers: UInt32, onPress: @escaping () -> Void) -> Bool {
        unregister()
        var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        guard InstallEventHandler(GetApplicationEventTarget(), handleHotKeyPress, 1, &pressed,
                                  Unmanaged.passUnretained(self).toOpaque(), &handler) == noErr else { return false }
        Self.lastID += 1
        hotKeyID = EventHotKeyID(signature: Self.signature, id: Self.lastID)
        guard RegisterEventHotKey(keyCode, modifiers, hotKeyID, GetApplicationEventTarget(),
                                  OptionBits(kEventHotKeyExclusive), &hotKey) == noErr else {
            unregister()
            return false
        }
        self.onPress = onPress
        return true
    }

    func unregister() {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let handler { RemoveEventHandler(handler) }
        hotKey = nil
        handler = nil
        onPress = nil
    }

    /// Runs `onPress` when `id` is the registered key; false for any other key.
    fileprivate func press(_ id: EventHotKeyID) -> Bool {
        guard let onPress, id.signature == hotKeyID.signature, id.id == hotKeyID.id else { return false }
        onPress()
        return true
    }
}

/// Carbon calls this on the main thread for each hot key press of the app; `registrar` is the
/// `CarbonHotKeyRegistrar` that installed it, which removes it before it goes away.
private nonisolated func handleHotKeyPress(_ call: EventHandlerCallRef?, _ event: EventRef?,
                                           _ registrar: UnsafeMutableRawPointer?) -> OSStatus {
    var id = EventHotKeyID()
    guard let event, let registrar,
          GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                            MemoryLayout<EventHotKeyID>.size, nil, &id) == noErr
    else { return OSStatus(eventNotHandledErr) }
    let owner = Unmanaged<CarbonHotKeyRegistrar>.fromOpaque(registrar).takeUnretainedValue()
    return MainActor.assumeIsolated { owner.press(id) ? OSStatus(noErr) : OSStatus(eventNotHandledErr) }
}

/// The fixed shortcut ⌃⌥⌘S, which switches the snow on and off from any app.
final class GlobalHotKey {
    static let keyCode = UInt32(kVK_ANSI_S)
    static let modifiers = UInt32(controlKey | optionKey | cmdKey)
    private let registrar: HotKeyRegistering
    private let onPress: () -> Void
    private(set) var status = HotKeyStatus.off

    init(registrar: HotKeyRegistering = CarbonHotKeyRegistrar(), onPress: @escaping () -> Void) {
        self.registrar = registrar
        self.onPress = onPress
    }

    /// Registers or unregisters the shortcut; assigning the current value does nothing.
    var isEnabled = false {
        didSet {
            guard isEnabled != oldValue else { return }
            if isEnabled {
                status = registrar.register(keyCode: Self.keyCode, modifiers: Self.modifiers, onPress: onPress) ? .active : .taken
            } else {
                registrar.unregister()
                status = .off
            }
        }
    }
}
