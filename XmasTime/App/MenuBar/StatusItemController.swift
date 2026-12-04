import AppKit

/// What the menu bar item shows.
struct StatusContent: Equatable {
    /// The days left, as the sign counts them; empty when there is no count to show.
    var dayCount: String
    /// The greyed look while no snow is shown.
    var isDimmed: Bool
}

/// The snowflake in the menu bar: the day count beside it, kept current every minute, at midnight and when the
/// clock or the time zone changes, and a menu rebuilt each time it opens.
final class StatusItemController: NSObject, NSMenuDelegate {
    private let item: NSStatusItem
    private let content: () -> StatusContent
    private let makeMenu: () -> NSMenu
    private let minute: RepeatingTask
    private var following: [Task<Void, Never>] = []

    /// Puts the item in the menu bar at once. `content` is read on every refresh and `makeMenu` each time the menu
    /// opens; the controller keeps both for its whole life, so neither may hold its owner strongly.
    init(content: @escaping () -> StatusContent, makeMenu: @escaping () -> NSMenu,
         minute: RepeatingTask = RepeatingTask(every: .seconds(60)), center: NotificationCenter = .default) {
        self.content = content
        self.makeMenu = makeMenu
        self.minute = minute
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        item.button?.image = StatusIcon.image()
        item.button?.imagePosition = .imageLeading
        item.button?.setAccessibilityLabel(String(localized: "status.accessibility", defaultValue: "X-mas Time",
                                                  comment: "Accessibility label of the menu bar icon"))
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        refresh()
        // The day count changes at midnight, and when the clock or the time zone is changed; the minute tick also
        // follows a clock moved by `-fakeDate`.
        minute.start { [weak self] in self?.refresh() }
        let names: [Notification.Name] = [.NSCalendarDayChanged, .NSSystemClockDidChange, .NSSystemTimeZoneDidChange]
        following = names.map { center.follow($0) { [weak self] _ in self?.refresh() } }
    }

    isolated deinit {
        minute.stop()
        following.forEach { $0.cancel() }
        NSStatusBar.system.removeStatusItem(item)
    }

    /// The text beside the icon now.
    var title: String { item.button?.title ?? "" }

    var isDimmed: Bool { item.button?.appearsDisabled ?? false }

    /// Brings the day count and the greyed look up to date.
    func refresh() {
        let shown = content()
        item.button?.title = StatusIcon.title(dayCount: shown.dayCount)
        item.button?.appearsDisabled = shown.isDimmed
    }

    /// Refreshes the count and replaces the menu's items with those of a fresh menu.
    func menuNeedsUpdate(_ menu: NSMenu) {
        // Opening the menu also brings the day count up to date.
        refresh()
        let fresh = makeMenu()
        menu.removeAllItems()
        fresh.items.forEach { entry in
            fresh.removeItem(entry)
            menu.addItem(entry)
        }
        menu.autoenablesItems = false
    }
}
