import Foundation

enum AppEnvironment {
    /// True when the process was launched by the test runner.
    static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }
}
