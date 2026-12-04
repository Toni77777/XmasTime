import Foundation
import Testing
@testable import XmasTime

@Test func gustIsAtLeastOneAndSometimesStrong() {
    let samples = stride(from: 0.0, to: 600.0, by: 0.1).map { Wind.gust(at: $0) }
    #expect(samples.allSatisfy { $0 >= 1 && $0 <= 2.2001 })
    #expect(samples.max()! > 2.0)
    #expect(Double(samples.filter { $0 > 1.5 }.count) / Double(samples.count) < 0.2)
}
@Test func windIsBoundedAndSmooth() {
    var previous = Wind.speed(at: 0, scale: 1)
    stride(from: 0.1, to: 600.0, by: 0.1).forEach { t in
        let now = Wind.speed(at: t, scale: 1)
        #expect(abs(now) <= 101.3)
        #expect(abs(now - previous) <= 7.5)
        previous = now
    }
}
@Test func windScalesLinearly() {
    #expect(abs(Wind.speed(at: 12.3, scale: 2) - 2 * Wind.speed(at: 12.3, scale: 1)) < 0.001)
}
@Test func windIsSmoothAfterMonthsOfUptime() {      // 115 days
    let t = 1.0e7
    #expect(abs(Wind.speed(at: t + 1.0 / 60, scale: 1) - Wind.speed(at: t, scale: 1)) < 2)
    #expect(Wind.speed(at: t + 1.0 / 60, scale: 1) != Wind.speed(at: t, scale: 1))
}
