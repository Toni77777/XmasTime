import Foundation
import Testing
@testable import XmasTime

@Test func bundleIdentifierIsFixed() {
    #expect(Bundle.main.bundleIdentifier == "pl.winter.time.XmasTime")
}
