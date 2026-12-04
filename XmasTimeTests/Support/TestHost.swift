import Foundation
import Testing

/// Where the suite runs.
nonisolated enum TestHost {
    /// True on the CI machine, a virtual Mac. The CI workflow sets TEST_RUNNER_XMAS_TIME_CI=1, which xcodebuild
    /// hands to the test process as XMAS_TIME_CI.
    static var isCI: Bool { ProcessInfo.processInfo.environment["XMAS_TIME_CI"] == "1" }
}

nonisolated extension Trait where Self == ConditionTrait {
    /// For a test whose verdict depends on the Mac it runs on rather than on the code: skipped on CI with `reason`,
    /// run everywhere else. Never a way to quiet a test that fails.
    static func notOnCI(_ reason: Comment, sourceLocation: SourceLocation = #_sourceLocation) -> Self {
        .disabled(if: TestHost.isCI, reason, sourceLocation: sourceLocation)
    }
}
