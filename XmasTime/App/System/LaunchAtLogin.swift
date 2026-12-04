import AppKit
import Observation
import ServiceManagement

/// What the system says about the app's login item.
enum LoginItemStatus: Equatable {
    case enabled
    case notRegistered
    case requiresApproval
    case notFound
}

/// The system's login item for the app; tests use a fake.
protocol LoginItemService {
    var status: LoginItemStatus { get }
    func register() throws
    func unregister() throws
}

/// The real login item: the app itself, through `SMAppService`.
struct MainAppLoginItem: LoginItemService {
    var status: LoginItemStatus {
        switch SMAppService.mainApp.status {
        case .enabled: .enabled
        case .requiresApproval: .requiresApproval
        case .notFound: .notFound
        case .notRegistered: .notRegistered
        @unknown default: .notRegistered
        }
    }

    func register() throws {
        try SMAppService.mainApp.register()
    }

    func unregister() throws {
        try SMAppService.mainApp.unregister()
    }
}

/// The "Open at login" switch: always shows what the system reports, with the reason when it refuses.
@Observable
final class LaunchAtLogin {
    private let service: LoginItemService
    private(set) var isOn = false
    private(set) var problem: String?
    private(set) var needsApproval = false
    @ObservationIgnored private var following: Task<Void, Never>?

    /// Reads the status again whenever the app becomes active, so a choice made in System Settings shows on return.
    init(service: LoginItemService, center: NotificationCenter = .default) {
        self.service = service
        following = center.follow(NSApplication.didBecomeActiveNotification) { [weak self] _ in self?.refresh() }
    }

    isolated deinit {
        following?.cancel()
    }

    /// Registers or removes the login item, then shows the system's answer; a refusal, or a registration that leaves
    /// the switch off without asking for approval, says why.
    func set(_ on: Bool) {
        do {
            if on {
                try service.register()
            } else {
                try service.unregister()
            }
            refresh()
            if on, !isOn, !needsApproval {
                problem = String(
                    localized: "settings.general.loginNotEnabled",
                    defaultValue: """
                    macOS did not add X-mas Time to the login items. \
                    You can add it in System Settings > General > Login Items & Extensions.
                    """,
                    comment: "Settings, General: shown when the system accepted the login item without an error but did not switch it on")
            }
        } catch {
            refresh()
            problem = on
                ? String(
                    localized: "settings.general.loginFailed",
                    defaultValue: """
                    X-mas Time could not be added to the login items (\(error.localizedDescription)). \
                    You can add it in System Settings > General > Login Items & Extensions.
                    """,
                    comment: "Settings, General: shown when the system refused the login item; the placeholder is its reason")
                : String(
                    localized: "settings.general.loginRemovalFailed",
                    defaultValue: """
                    X-mas Time could not be removed from the login items (\(error.localizedDescription)). \
                    You can remove it in System Settings > General > Login Items & Extensions.
                    """,
                    comment: "Settings, General: shown when the system refused to remove the login item; the placeholder is its reason")
        }
    }

    /// Reads the system's status again.
    func refresh() {
        let status = service.status
        isOn = status == .enabled
        needsApproval = status == .requiresApproval
        problem = needsApproval
            ? String(localized: "settings.general.loginNeedsApproval",
                     defaultValue: "Allow X-mas Time in System Settings to open it at login.",
                     comment: "Settings, General: shown when the user must allow the login item in System Settings")
            : nil
    }

    func openLoginItems() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
