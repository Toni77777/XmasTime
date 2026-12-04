import Foundation
import Testing
@testable import XmasTime

@Test func theBundleNamesTheAppAndItsRelease() {
    let info = Bundle.main.infoDictionary ?? [:]
    func value(_ key: String) -> String { info[key] as? String ?? "" }
    #expect(value("CFBundleName") == "X-mas Time" && value("CFBundleDisplayName") == "X-mas Time")
    #expect(value("CFBundleExecutable") == "XmasTime" && value("CFBundleIdentifier") == "pl.winter.time.XmasTime")
    let version = value("CFBundleShortVersionString").split(separator: ".")
    #expect(version.count == 3 && version.allSatisfy { Int($0) != nil } && (Int(value("CFBundleVersion")) ?? 0) >= 1)
    #expect(value("LSMinimumSystemVersion") == "26.0" && value("LSApplicationCategoryType") == "public.app-category.entertainment")
    #expect(value("NSHumanReadableCopyright") == "© 2026 Anton Paliakou" && value("CFBundleDevelopmentRegion") == "en")
}
