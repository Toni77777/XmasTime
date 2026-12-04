import Foundation
import Testing
@testable import XmasTime

@Test func localTimeReadsItsWallClock() {
    let time = LocalTime(wallClock: WallClock(offset: 3600), calendar: Calendar(identifier: .gregorian))
    #expect(abs(time.now.timeIntervalSince(Date()) - 3600) < 1)
}
