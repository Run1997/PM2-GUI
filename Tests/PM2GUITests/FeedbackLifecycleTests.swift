import XCTest
@testable import PM2GUI

@MainActor
final class FeedbackLifecycleTests: XCTestCase {
    func testSuccessFeedbackAutoDismisses() async {
        let repository = PM2Repository(
            runner: StubShellCommandRunner(shellResults: [
                "command -v node": .failure,
                "command -v pm2": .failure
            ])
        )
        let model = AppModel(
            settings: .default,
            repository: repository,
            saveSettings: { _ in },
            feedbackDismissDelay: { kind in
                kind == .success ? .milliseconds(10) : nil
            }
        )

        await model.saveSettings()
        XCTAssertEqual(model.feedback?.kind, .success)

        try? await Task.sleep(for: .milliseconds(50))

        XCTAssertNil(model.feedback)
    }

    func testErrorFeedbackDoesNotAutoDismiss() async {
        let repository = PM2Repository(runner: StubShellCommandRunner(shellResults: [:]))
        let settings = AppSettings(
            language: .english,
            pm2BinaryPath: "/not/executable/pm2",
            nodeBinaryPath: nil,
            pm2HomePath: nil,
            refreshIntervalSeconds: 3,
            logTailLineCount: 200,
            autoRefreshLogs: true
        )
        let model = AppModel(
            settings: settings,
            repository: repository,
            saveSettings: { _ in },
            feedbackDismissDelay: { kind in
                kind == .success ? .milliseconds(10) : nil
            }
        )

        await model.refreshDiagnostics()
        XCTAssertEqual(model.feedback?.kind, .error)

        try? await Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(model.feedback?.kind, .error)
    }

    func testReplacingSuccessFeedbackCancelsPreviousDismissTask() async {
        let repository = PM2Repository(
            runner: StubShellCommandRunner(shellResults: [
                "command -v node": .failure,
                "command -v pm2": .failure
            ])
        )
        let model = AppModel(
            settings: .default,
            repository: repository,
            saveSettings: { _ in },
            feedbackDismissDelay: { kind in
                kind == .success ? .milliseconds(30) : nil
            }
        )

        await model.saveSettings()
        try? await Task.sleep(for: .milliseconds(10))
        await model.saveSettings()

        try? await Task.sleep(for: .milliseconds(25))

        XCTAssertEqual(model.feedback?.kind, .success)

        try? await Task.sleep(for: .milliseconds(20))

        XCTAssertNil(model.feedback)
    }
}
