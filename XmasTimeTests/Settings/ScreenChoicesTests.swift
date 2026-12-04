import Testing
@testable import XmasTime

@Test func theMainScreenComesFirst() {
    #expect(ScreenChoices.list(connected: [(1, "Built-in Retina Display"), (2, "LG UltraFine")], saved: 0).map(\.name) == ["Main screen", "Built-in Retina Display", "LG UltraFine"])
    #expect(ScreenChoices.list(connected: [(1, "Built-in Retina Display")], saved: 9).map(\.id) == [0, 1, 9])
    #expect(ScreenChoices.list(connected: [(1, "Built-in Retina Display")], saved: 9).last?.name == "Disconnected screen")
}
