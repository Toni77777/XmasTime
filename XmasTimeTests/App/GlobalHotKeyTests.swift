import Carbon.HIToolbox
import Testing
@testable import XmasTime

/// Stands in for Carbon, so no test registers the real ⌃⌥⌘S, which the running app may hold.
final class FakeRegistrar: HotKeyRegistering {
    var accepts = true, registrations = 0, unregistrations = 0
    var press: (() -> Void)?
    func register(keyCode: UInt32, modifiers: UInt32, onPress: @escaping () -> Void) -> Bool {
        registrations += 1; press = onPress; return accepts
    }
    func unregister() { unregistrations += 1; press = nil }
    /// The `makeHotKey` every launched `AppDelegate` in the tests is given.
    var makeHotKey: (@escaping () -> Void) -> GlobalHotKey { { GlobalHotKey(registrar: self, onPress: $0) } }
}

@Test func theShortcutIsControlOptionCommandS() {
    #expect(GlobalHotKey.keyCode == UInt32(kVK_ANSI_S) && GlobalHotKey.modifiers == UInt32(controlKey | optionKey | cmdKey))
}
@Test func enablingRegistersOnceAndAPressReachesTheApp() {
    let fake = FakeRegistrar(); var presses = 0
    let key = GlobalHotKey(registrar: fake) { presses += 1 }
    #expect(key.status == .off)
    key.isEnabled = true; key.isEnabled = true
    #expect(fake.registrations == 1 && key.status == .active)
    fake.press?(); #expect(presses == 1)
    key.isEnabled = false
    #expect(fake.unregistrations == 1 && key.status == .off)
}
@Test func aTakenShortcutIsReported() {
    let fake = FakeRegistrar(); fake.accepts = false
    let key = GlobalHotKey(registrar: fake) {}
    key.isEnabled = true
    #expect(key.status == .taken)
    key.isEnabled = false
    #expect(key.status == .off)
}
@Test(.notOnCI("registers a real global shortcut with the window server")) func carbonRegistersAndReleasesACombination() {
    let carbon = CarbonHotKeyRegistrar()
    #expect(carbon.register(keyCode: UInt32(kVK_F19), modifiers: UInt32(controlKey | optionKey | cmdKey)) {})   // unlikely to be taken
    carbon.unregister()
    #expect(carbon.register(keyCode: UInt32(kVK_F19), modifiers: UInt32(controlKey | optionKey | cmdKey)) {})
    carbon.unregister()
}
