import AppKit
import Testing
@testable import XmasTime

private final class Box { var content = StatusContent(dayCount: "22", isDimmed: false) }
private final class Target: NSObject, SnowMenuActions {
    @objc func toggleSnow(_ sender: Any?) {}
    @objc func choosePreset(_ sender: NSMenuItem) {}
    @objc func toggleTreeAndSnowman(_ sender: Any?) {}
    @objc func chooseLayer(_ sender: NSMenuItem) {}
    @objc func showFireworks(_ sender: Any?) {}
    @objc func showSleigh(_ sender: Any?) {}
    @objc func showSettings(_ sender: Any?) {}
}

private func yielding() -> RepeatingTask { RepeatingTask(pause: { await Task.yield() }) }

/// A minute that does not come round while a test runs.
private func idle() -> RepeatingTask { RepeatingTask(every: .seconds(3600)) }

private func wait(until done: () -> Bool) async {
    var turns = 0
    while !done(), turns < 100 {
        await Task.yield()
        turns += 1
    }
}

private func controller(_ box: Box, minute: RepeatingTask = idle(), center: NotificationCenter = NotificationCenter()) -> StatusItemController {
    let target = Target()
    return StatusItemController(content: { box.content },
                                makeMenu: { AppMenu.make(for: .statusBar, state: MenuState(isEnabled: true, preset: .heavy, showsTreeAndSnowman: true,
                                                                                           layer: .behindWindows, canPlayShows: true), target: target) },
                                minute: minute, center: center)
}

@Test func theItemShowsTheDayCountAndTheGreyedLook() {
    let box = Box(), item = controller(box)
    #expect(item.title == " 22" && !item.isDimmed)
    box.content = StatusContent(dayCount: "", isDimmed: true)
    item.refresh()
    #expect(item.title == "" && item.isDimmed)
}
@Test func theMinuteTickBringsTheCountUpToDate() async {
    let box = Box(), item = controller(box, minute: yielding())
    box.content.dayCount = "21"
    await wait { item.title != " 22" }
    #expect(item.title == " 21")
}
@Test func midnightAndClockChangesBringTheCountUpToDate() async {
    let box = Box(), center = NotificationCenter(), item = controller(box, center: center)
    let names: [Notification.Name] = [.NSCalendarDayChanged, .NSSystemClockDidChange, .NSSystemTimeZoneDidChange]
    for (count, name) in zip(["21", "20", "19"], names) {
        box.content.dayCount = count
        center.post(name: name, object: nil)
        await wait { item.title == " \(count)" }
        #expect(item.title == " \(count)", "after \(name.rawValue)")
    }
}
@Test func openingTheMenuFillsItAfresh() {
    let box = Box(), item = controller(box), menu = NSMenu()
    box.content.dayCount = "20"
    item.menuNeedsUpdate(menu)
    #expect(menu.items.map(\.title) == ["Turn Snow Off", "", "Snow Intensity", "Snowman and Tree", "Layer", "", "Show Fireworks", "Show Sleigh", "",
                                        "Settings…", "", "Quit X-mas Time"])
    #expect(!menu.autoenablesItems && item.title == " 20")
    item.menuNeedsUpdate(menu)
    #expect(menu.items.count == 12)
}
@Test func aReleasedItemStopsFollowing() async {
    let minute = yielding()
    var item: StatusItemController? = controller(Box(), minute: minute)
    weak let watched = item
    item = nil
    for _ in 0..<10 { await Task.yield() }
    #expect(watched == nil && !minute.isRunning)
}
