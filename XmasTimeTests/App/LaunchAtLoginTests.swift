import AppKit
import Testing
@testable import XmasTime

private struct Refusal: LocalizedError { var errorDescription: String? { "Operation not permitted" } }
final class FakeLoginItem: LoginItemService {
    var status: LoginItemStatus = .notRegistered
    var fails = false
    var unregisterFails = false
    var statusAfterRegister: LoginItemStatus = .enabled
    func register() throws {
        if fails { throw Refusal() }
        status = statusAfterRegister
    }

    func unregister() throws {
        if unregisterFails { throw Refusal() }
        status = .notRegistered
    }
}

@Test func theSwitchShowsTheSystemsStatus() {
    let fake = FakeLoginItem(); fake.status = .enabled
    let login = LaunchAtLogin(service: fake); login.refresh()
    #expect(login.isOn && login.problem == nil)
    login.set(false)
    #expect(!login.isOn && fake.status == .notRegistered && login.problem == nil)
    login.set(true)
    #expect(login.isOn)
}
@Test func aFailedRegistrationTurnsTheSwitchOffWithTheReason() {
    let fake = FakeLoginItem(); fake.fails = true
    let login = LaunchAtLogin(service: fake)
    login.set(true)
    #expect(!login.isOn && login.problem?.contains("Operation not permitted") == true && !login.needsApproval)
}
@Test func approvalIsAskedFor() {
    let fake = FakeLoginItem(); fake.statusAfterRegister = .requiresApproval
    let login = LaunchAtLogin(service: fake)
    login.set(true)
    #expect(!login.isOn && login.needsApproval && login.problem == "Allow X-mas Time in System Settings to open it at login.")
}
@Test func aRegistrationThatDoesNotTakeSaysSo() {
    let fake = FakeLoginItem(); fake.statusAfterRegister = .notFound
    let login = LaunchAtLogin(service: fake)
    login.set(true)
    #expect(!login.isOn && !login.needsApproval
        && login.problem == "macOS did not add X-mas Time to the login items. You can add it in System Settings > General > Login Items & Extensions.")
}
@Test func aFailedRemovalSaysItWasNotRemoved() {
    let fake = FakeLoginItem(); fake.status = .enabled; fake.unregisterFails = true
    let login = LaunchAtLogin(service: fake)
    login.set(false)
    #expect(login.isOn && login.problem
        == "X-mas Time could not be removed from the login items (Operation not permitted). You can remove it in System Settings > General > Login Items & Extensions.")
}
@Test func becomingActiveReadsTheStatusAgain() async {
    let fake = FakeLoginItem(), center = NotificationCenter()
    let login = LaunchAtLogin(service: fake, center: center)
    login.set(true); fake.status = .notRegistered
    center.post(name: NSApplication.didBecomeActiveNotification, object: nil)
    for _ in 0..<10 { await Task.yield() }
    #expect(!login.isOn)
    fake.status = .enabled
    center.post(name: NSApplication.didBecomeActiveNotification, object: nil)
    for _ in 0..<10 { await Task.yield() }
    #expect(login.isOn && login.problem == nil)
}
