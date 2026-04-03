import Foundation
import XCTest
@testable import PM2GUI

@MainActor
final class MenuBarModelTests: XCTestCase {
    func testRefreshBuildsSummaryCountsFromFetchedProcesses() async throws {
        let model = MenuBarModel(
            settingsProvider: { AppSettings.default },
            repository: PM2Repository(runner: StubShellCommandRunner(shellResults: [:])),
            fetchDiagnostics: {
                EnvironmentDiagnostics(
                    nodePath: "/opt/homebrew/bin/node",
                    pm2Path: "/opt/homebrew/bin/pm2",
                    pm2Home: nil,
                    nodeVersion: "v22.0.0",
                    pm2Version: "6.0.0",
                    shellPath: "/bin/zsh",
                    isPM2Reachable: true,
                    diagnosticMessages: ["reachable"]
                )
            },
            fetchProcesses: {
                try decodeFixtureProcesses(
                    """
                    [
                      {
                        "pm_id": 4,
                        "name": "worker",
                        "monit": { "cpu": 0, "memory": 0 },
                        "pm2_env": { "status": "stopped", "restart_time": 1, "pm_uptime": 1710000000000 }
                      },
                      {
                        "pm_id": 2,
                        "name": "api",
                        "monit": { "cpu": 0, "memory": 0 },
                        "pm2_env": { "status": "online", "restart_time": 0, "pm_uptime": 1710000000000 }
                      },
                      {
                        "pm_id": 7,
                        "name": "cron",
                        "monit": { "cpu": 0, "memory": 0 },
                        "pm2_env": { "status": "errored", "restart_time": 3, "pm_uptime": 1710000000000 }
                      }
                    ]
                    """
                )
            },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        await model.refresh()

        XCTAssertEqual(model.summary.totalCount, 3)
        XCTAssertEqual(model.summary.onlineCount, 1)
        XCTAssertEqual(model.summary.stoppedCount, 1)
        XCTAssertEqual(model.summary.erroredCount, 1)
        XCTAssertEqual(model.summary.primaryMessage, L10n(language: .english).pm2ReachableSummary)
        XCTAssertNotNil(model.summary.lastRefreshDate)
        XCTAssertEqual(model.processes.map(\.name), ["api", "cron", "worker"])
    }

    func testRefreshIfNeededRefreshesWhenNoPreviousAttemptExists() async {
        let diagnosticsFetchCount = CounterBox()
        let model = MenuBarModel(
            settingsProvider: { AppSettings.default },
            repository: PM2Repository(runner: StubShellCommandRunner(shellResults: [:])),
            fetchDiagnostics: {
                await diagnosticsFetchCount.increment()
                return EnvironmentDiagnostics(
                    nodePath: "/opt/homebrew/bin/node",
                    pm2Path: "/opt/homebrew/bin/pm2",
                    pm2Home: nil,
                    nodeVersion: "v22.0.0",
                    pm2Version: "6.0.0",
                    shellPath: "/bin/zsh",
                    isPM2Reachable: true,
                    diagnosticMessages: ["reachable"]
                )
            },
            fetchProcesses: { [] },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        await model.refreshIfNeeded()

        let count = await diagnosticsFetchCount.read()
        XCTAssertEqual(count, 1)
        XCTAssertNotNil(model.summary.lastRefreshDate)
    }

    func testRefreshIfNeededSkipsWhenRecentAttemptExists() async {
        let diagnosticsFetchCount = CounterBox()
        let model = MenuBarModel(
            settingsProvider: { AppSettings.default },
            repository: PM2Repository(runner: StubShellCommandRunner(shellResults: [:])),
            fetchDiagnostics: {
                await diagnosticsFetchCount.increment()
                return EnvironmentDiagnostics.empty
            },
            fetchProcesses: { [] },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        model.summary.lastRefreshDate = .now
        await model.refreshIfNeeded()

        let count = await diagnosticsFetchCount.read()
        XCTAssertEqual(count, 0)
    }

    func testRefreshIfNeededDoesNotThrottleAfterFailedAttemptWithoutSnapshot() async {
        let diagnosticsFetchCount = CounterBox()
        let model = MenuBarModel(
            settingsProvider: { AppSettings.default },
            repository: PM2Repository(runner: StubShellCommandRunner(shellResults: [:])),
            fetchDiagnostics: {
                await diagnosticsFetchCount.increment()
                return EnvironmentDiagnostics(
                    nodePath: "/opt/homebrew/bin/node",
                    pm2Path: "/opt/homebrew/bin/pm2",
                    pm2Home: nil,
                    nodeVersion: "v22.0.0",
                    pm2Version: "6.0.0",
                    shellPath: "/bin/zsh",
                    isPM2Reachable: true,
                    diagnosticMessages: ["reachable"]
                )
            },
            fetchProcesses: {
                throw TestError(message: "process refresh failed")
            },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        await model.refresh()
        XCTAssertNil(model.summary.lastRefreshDate)

        await model.refreshIfNeeded()

        let count = await diagnosticsFetchCount.read()
        XCTAssertEqual(count, 2)
    }

    func testRefreshUsesDiagnosticsWhenPM2IsUnavailableAndSkipsProcessFetch() async {
        let processFetchCount = CounterBox()
        let model = MenuBarModel(
            settingsProvider: { AppSettings.default },
            repository: PM2Repository(runner: StubShellCommandRunner(shellResults: [:])),
            fetchDiagnostics: {
                EnvironmentDiagnostics(
                    nodePath: nil,
                    pm2Path: nil,
                    pm2Home: nil,
                    nodeVersion: nil,
                    pm2Version: nil,
                    shellPath: "/bin/zsh",
                    isPM2Reachable: false,
                    diagnosticMessages: ["PM2 missing"]
                )
            },
            fetchProcesses: {
                await processFetchCount.increment()
                return []
            },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        await model.refresh()

        XCTAssertFalse(model.summary.isReachable)
        XCTAssertEqual(model.summary.primaryMessage, "PM2 missing")
        XCTAssertEqual(model.summary.totalCount, 0)
        XCTAssertTrue(model.processes.isEmpty)
        let fetchCount = await processFetchCount.read()
        XCTAssertEqual(fetchCount, 0)
        XCTAssertNil(model.summary.lastRefreshDate)
    }

    func testProcessFetchFailurePreservesLastSuccessfulSnapshotAndSetsFeedback() async throws {
        let sequence = ProcessSequenceBox()
        let initial = try decodeFixtureProcess(
            """
            {
              "pm_id": 1,
              "name": "api",
              "monit": { "cpu": 0, "memory": 0 },
              "pm2_env": { "status": "online", "restart_time": 0, "pm_uptime": 1710000000000 }
            }
            """
        )
        let model = MenuBarModel(
            settingsProvider: { AppSettings.default },
            repository: PM2Repository(runner: StubShellCommandRunner(shellResults: [:])),
            fetchDiagnostics: {
                EnvironmentDiagnostics(
                    nodePath: "/opt/homebrew/bin/node",
                    pm2Path: "/opt/homebrew/bin/pm2",
                    pm2Home: nil,
                    nodeVersion: "v22.0.0",
                    pm2Version: "6.0.0",
                    shellPath: "/bin/zsh",
                    isPM2Reachable: true,
                    diagnosticMessages: ["reachable"]
                )
            },
            fetchProcesses: {
                try await sequence.next(success: [initial], failure: "process refresh failed")
            },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        await model.refresh()
        let firstSummary = model.summary
        let firstProcesses = model.processes

        await model.refresh()

        XCTAssertEqual(model.processes, firstProcesses)
        XCTAssertEqual(model.summary, firstSummary)
        XCTAssertEqual(model.feedback?.kind, .error)
        XCTAssertEqual(model.feedback?.title, L10n(language: .english).processRefreshFailed)
    }

    func testProcessFetchFailureWithoutSnapshotUsesFailurePrimaryMessage() async {
        let model = MenuBarModel(
            settingsProvider: { AppSettings.default },
            repository: PM2Repository(runner: StubShellCommandRunner(shellResults: [:])),
            fetchDiagnostics: {
                EnvironmentDiagnostics(
                    nodePath: "/opt/homebrew/bin/node",
                    pm2Path: "/opt/homebrew/bin/pm2",
                    pm2Home: nil,
                    nodeVersion: "v22.0.0",
                    pm2Version: "6.0.0",
                    shellPath: "/bin/zsh",
                    isPM2Reachable: true,
                    diagnosticMessages: ["reachable"]
                )
            },
            fetchProcesses: {
                throw TestError(message: "process refresh failed")
            },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        await model.refresh()

        XCTAssertEqual(model.summary.primaryMessage, L10n(language: .english).processRefreshFailed)
        XCTAssertNil(model.summary.lastRefreshDate)
        XCTAssertNotEqual(model.summary.primaryMessage, L10n(language: .english).pm2ReachableSummary)
        XCTAssertEqual(model.feedback?.kind, .error)
    }

    func testSuccessfulRefreshClearsStaleErrorFeedback() async throws {
        let processSequence = FailThenSuccessProcessSequenceBox()
        let process = try decodeFixtureProcess(
            """
            {
              "pm_id": 3,
              "name": "api",
              "monit": { "cpu": 0, "memory": 0 },
              "pm2_env": { "status": "online", "restart_time": 0, "pm_uptime": 1710000000000 }
            }
            """
        )
        let model = MenuBarModel(
            settingsProvider: { AppSettings.default },
            repository: PM2Repository(runner: StubShellCommandRunner(shellResults: [:])),
            fetchDiagnostics: {
                EnvironmentDiagnostics(
                    nodePath: "/opt/homebrew/bin/node",
                    pm2Path: "/opt/homebrew/bin/pm2",
                    pm2Home: nil,
                    nodeVersion: "v22.0.0",
                    pm2Version: "6.0.0",
                    shellPath: "/bin/zsh",
                    isPM2Reachable: true,
                    diagnosticMessages: ["reachable"]
                )
            },
            fetchProcesses: {
                try await processSequence.next(success: [process], failure: "transient refresh failure")
            },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        await model.refresh()
        XCTAssertEqual(model.feedback?.kind, .error)
        XCTAssertEqual(model.summary.primaryMessage, L10n(language: .english).processRefreshFailed)

        await model.refresh()
        XCTAssertNil(model.feedback)
        XCTAssertEqual(model.processes.map(\.name), ["api"])
        XCTAssertEqual(model.summary.totalCount, 1)
    }

    func testUnreachableRefreshClearsStaleRefreshErrorFeedback() async {
        let diagnosticsSequence = DiagnosticsSequenceBox(
            values: [
                EnvironmentDiagnostics(
                    nodePath: "/opt/homebrew/bin/node",
                    pm2Path: "/opt/homebrew/bin/pm2",
                    pm2Home: nil,
                    nodeVersion: "v22.0.0",
                    pm2Version: "6.0.0",
                    shellPath: "/bin/zsh",
                    isPM2Reachable: true,
                    diagnosticMessages: ["reachable"]
                ),
                EnvironmentDiagnostics(
                    nodePath: nil,
                    pm2Path: nil,
                    pm2Home: nil,
                    nodeVersion: nil,
                    pm2Version: nil,
                    shellPath: "/bin/zsh",
                    isPM2Reachable: false,
                    diagnosticMessages: ["PM2 missing"]
                )
            ]
        )
        let model = MenuBarModel(
            settingsProvider: { AppSettings.default },
            repository: PM2Repository(runner: StubShellCommandRunner(shellResults: [:])),
            fetchDiagnostics: { try await diagnosticsSequence.next() },
            fetchProcesses: {
                throw TestError(message: "refresh failed")
            },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        await model.refresh()
        XCTAssertEqual(model.feedback?.kind, .error)

        await model.refresh()

        XCTAssertNil(model.feedback)
        XCTAssertFalse(model.summary.isReachable)
        XCTAssertEqual(model.summary.primaryMessage, "PM2 missing")
    }

    func testSuccessfulRefreshPreservesActionErrorFeedback() async throws {
        let process = try decodeFixtureProcess(
            """
            {
              "pm_id": 9,
              "name": "jobs",
              "monit": { "cpu": 0, "memory": 0 },
              "pm2_env": { "status": "stopped", "restart_time": 0, "pm_uptime": 1710000000000 }
            }
            """
        )
        let model = MenuBarModel(
            settingsProvider: { AppSettings.default },
            repository: PM2Repository(runner: FailingActionShellCommandRunner()),
            fetchDiagnostics: {
                EnvironmentDiagnostics(
                    nodePath: "/opt/homebrew/bin/node",
                    pm2Path: "/opt/homebrew/bin/pm2",
                    pm2Home: nil,
                    nodeVersion: "v22.0.0",
                    pm2Version: "6.0.0",
                    shellPath: "/bin/zsh",
                    isPM2Reachable: true,
                    diagnosticMessages: ["reachable"]
                )
            },
            fetchProcesses: {
                [
                    try decodeFixtureProcess(
                        """
                        {
                          "pm_id": 9,
                          "name": "jobs",
                          "monit": { "cpu": 0, "memory": 0 },
                          "pm2_env": { "status": "online", "restart_time": 1, "pm_uptime": 1710000000000 }
                        }
                        """
                    )
                ]
            },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        await model.perform(.start, on: process)
        let expectedTitle = L10n(language: .english).actionFailed(L10n(language: .english).actionTitle(.start))
        let expectedMessage = "start failed"
        XCTAssertEqual(model.feedback?.kind, .error)
        XCTAssertEqual(model.feedback?.title, expectedTitle)
        XCTAssertEqual(model.feedback?.message, expectedMessage)

        await model.refresh()

        XCTAssertEqual(model.feedback?.kind, .error)
        XCTAssertEqual(model.feedback?.title, expectedTitle)
        XCTAssertEqual(model.feedback?.message, expectedMessage)
        XCTAssertEqual(model.processes.map(\.name), ["jobs"])
    }

    func testOverlappingRefreshIgnoresStaleResults() async throws {
        let gate = AsyncGate()
        let firstProcess = try decodeFixtureProcess(
            """
            {
              "pm_id": 11,
              "name": "old",
              "monit": { "cpu": 0, "memory": 0 },
              "pm2_env": { "status": "stopped", "restart_time": 0, "pm_uptime": 1710000000000 }
            }
            """
        )
        let secondProcess = try decodeFixtureProcess(
            """
            {
              "pm_id": 12,
              "name": "new",
              "monit": { "cpu": 0, "memory": 0 },
              "pm2_env": { "status": "online", "restart_time": 0, "pm_uptime": 1710000000000 }
            }
            """
        )
        let callBox = RefreshCallBox()
        let model = MenuBarModel(
            settingsProvider: { AppSettings.default },
            repository: PM2Repository(runner: StubShellCommandRunner(shellResults: [:])),
            fetchDiagnostics: {
                EnvironmentDiagnostics(
                    nodePath: "/opt/homebrew/bin/node",
                    pm2Path: "/opt/homebrew/bin/pm2",
                    pm2Home: nil,
                    nodeVersion: "v22.0.0",
                    pm2Version: "6.0.0",
                    shellPath: "/bin/zsh",
                    isPM2Reachable: true,
                    diagnosticMessages: ["reachable"]
                )
            },
            fetchProcesses: {
                let callNumber = await callBox.next()
                if callNumber == 1 {
                    await gate.wait()
                    return [firstProcess]
                }
                return [secondProcess]
            },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        let firstTask = Task { await model.refresh() }
        await gate.waitUntilBlocked()
        await model.refresh()
        await gate.release()
        await firstTask.value

        XCTAssertEqual(model.processes.map(\.name), ["new"])
        XCTAssertEqual(model.summary.totalCount, 1)
        XCTAssertEqual(model.summary.onlineCount, 1)
        XCTAssertEqual(model.summary.stoppedCount, 0)
    }

    func testPerformSuccessKeepsSuccessFeedbackWhenFollowupRefreshFails() async throws {
        let actionRunner = ActionShellCommandRunner()
        let process = try decodeFixtureProcess(
            """
            {
              "pm_id": 9,
              "name": "jobs",
              "monit": { "cpu": 0, "memory": 0 },
              "pm2_env": { "status": "stopped", "restart_time": 0, "pm_uptime": 1710000000000 }
            }
            """
        )
        let model = MenuBarModel(
            settingsProvider: { AppSettings.default },
            repository: PM2Repository(runner: actionRunner),
            fetchDiagnostics: {
                EnvironmentDiagnostics(
                    nodePath: "/opt/homebrew/bin/node",
                    pm2Path: "/opt/homebrew/bin/pm2",
                    pm2Home: nil,
                    nodeVersion: "v22.0.0",
                    pm2Version: "6.0.0",
                    shellPath: "/bin/zsh",
                    isPM2Reachable: true,
                    diagnosticMessages: ["reachable"]
                )
            },
            fetchProcesses: {
                throw TestError(message: "refresh failed after action")
            },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        await model.perform(.start, on: process)

        XCTAssertEqual(model.feedback?.kind, .success)
        XCTAssertEqual(model.feedback?.title, L10n(language: .english).actionComplete(L10n(language: .english).actionTitle(.start)))
        XCTAssertEqual(model.feedback?.message, L10n(language: .english).processUpdatedSuccessfully("jobs"))
    }

    func testPerformActionSuccessRefreshesIntoReachableSummaryAndProcesses() async throws {
        let actionRunner = ActionShellCommandRunner()
        let process = try decodeFixtureProcess(
            """
            {
              "pm_id": 9,
              "name": "jobs",
              "monit": { "cpu": 0, "memory": 0 },
              "pm2_env": { "status": "stopped", "restart_time": 0, "pm_uptime": 1710000000000 }
            }
            """
        )
        let model = MenuBarModel(
            settingsProvider: { AppSettings.default },
            repository: PM2Repository(runner: actionRunner),
            fetchDiagnostics: {
                EnvironmentDiagnostics(
                    nodePath: "/opt/homebrew/bin/node",
                    pm2Path: "/opt/homebrew/bin/pm2",
                    pm2Home: nil,
                    nodeVersion: "v22.0.0",
                    pm2Version: "6.0.0",
                    shellPath: "/bin/zsh",
                    isPM2Reachable: true,
                    diagnosticMessages: ["reachable"]
                )
            },
            fetchProcesses: {
                [
                    try decodeFixtureProcess(
                        """
                        {
                          "pm_id": 9,
                          "name": "jobs",
                          "monit": { "cpu": 0, "memory": 0 },
                          "pm2_env": { "status": "online", "restart_time": 1, "pm_uptime": 1710000000000 }
                        }
                        """
                    )
                ]
            },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        await model.perform(.start, on: process)

        XCTAssertFalse(model.isPerformingAction)
        let lastCommand = await actionRunner.readLastPM2Command()
        XCTAssertEqual(lastCommand, "start 9")
        XCTAssertEqual(model.feedback?.kind, .success)
        XCTAssertEqual(model.feedback?.title, L10n(language: .english).actionComplete(L10n(language: .english).actionTitle(.start)))
        XCTAssertEqual(model.feedback?.message, L10n(language: .english).processUpdatedSuccessfully("jobs"))
        XCTAssertTrue(model.summary.isReachable)
        XCTAssertEqual(model.summary.primaryMessage, L10n(language: .english).pm2ReachableSummary)
        XCTAssertEqual(model.summary.totalCount, 1)
        XCTAssertEqual(model.summary.onlineCount, 1)
        XCTAssertEqual(model.processes.map(\.name), ["jobs"])
        XCTAssertNotNil(model.summary.lastRefreshDate)
    }

    func testDiagnosticsFailurePreservesPreviousSuccessfulSnapshot() async throws {
        let diagnosticsSequence = DiagnosticsSequenceBox()
        let process = try decodeFixtureProcess(
            """
            {
              "pm_id": 10,
              "name": "svc",
              "monit": { "cpu": 0, "memory": 0 },
              "pm2_env": { "status": "online", "restart_time": 0, "pm_uptime": 1710000000000 }
            }
            """
        )
        let model = MenuBarModel(
            settingsProvider: { AppSettings.default },
            repository: PM2Repository(runner: StubShellCommandRunner(shellResults: [:])),
            fetchDiagnostics: {
                try await diagnosticsSequence.next()
            },
            fetchProcesses: { [process] },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        await model.refresh()
        let firstSummary = model.summary
        let firstProcesses = model.processes

        await model.refresh()

        XCTAssertEqual(model.summary, firstSummary)
        XCTAssertEqual(model.processes, firstProcesses)
        XCTAssertEqual(model.feedback?.kind, .error)
    }

    func testOverlappingActionsKeepBusyStateUntilAllComplete() async {
        let runner = BlockingActionShellCommandRunner()
        let model = MenuBarModel(
            settingsProvider: { AppSettings.default },
            repository: PM2Repository(runner: runner),
            fetchDiagnostics: {
                EnvironmentDiagnostics(
                    nodePath: "/opt/homebrew/bin/node",
                    pm2Path: "/opt/homebrew/bin/pm2",
                    pm2Home: nil,
                    nodeVersion: "v22.0.0",
                    pm2Version: "6.0.0",
                    shellPath: "/bin/zsh",
                    isPM2Reachable: true,
                    diagnosticMessages: ["reachable"]
                )
            },
            fetchProcesses: { [] },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        let first = Task { await model.savePM2State() }
        let firstStarted = await waitUntil { await runner.readCallCount() >= 1 }
        XCTAssertTrue(firstStarted)
        XCTAssertTrue(model.isPerformingAction)

        let second = Task { await model.resurrectPM2State() }
        let secondStarted = await waitUntil { await runner.readCallCount() >= 2 }
        XCTAssertTrue(secondStarted)
        XCTAssertTrue(model.isPerformingAction)

        await runner.releaseFirst()
        await first.value
        XCTAssertTrue(model.isPerformingAction)

        await runner.releaseSecond()
        await second.value
        XCTAssertFalse(model.isPerformingAction)
    }
}

private actor CounterBox {
    private var count = 0

    func increment() {
        count += 1
    }

    func read() -> Int { count }
}

private actor ActionShellCommandRunner: ShellCommandRunning {
    private var lastPM2Command: String?

    func runPM2(arguments: [String], settings: AppSettings) async throws -> CommandResult {
        let command = arguments.joined(separator: " ")
        lastPM2Command = command
        return CommandResult(stdout: "", stderr: "", exitCode: 0)
    }

    func runShell(_ command: String, settings: AppSettings) async throws -> CommandResult {
        throw ShellCommandError.commandFailed(
            command: command,
            result: CommandResult(stdout: "", stderr: "Unexpected command", exitCode: 1),
            .english
        )
    }

    func readLastPM2Command() -> String? {
        lastPM2Command
    }
}

private actor FailingActionShellCommandRunner: ShellCommandRunning {
    func runPM2(arguments: [String], settings: AppSettings) async throws -> CommandResult {
        throw TestError(message: "start failed")
    }

    func runShell(_ command: String, settings: AppSettings) async throws -> CommandResult {
        throw ShellCommandError.commandFailed(
            command: command,
            result: CommandResult(stdout: "", stderr: "Unexpected command", exitCode: 1),
            .english
        )
    }
}

private actor BlockingActionShellCommandRunner: ShellCommandRunning {
    private var callCount = 0
    private var firstContinuation: CheckedContinuation<Void, Never>?
    private var secondContinuation: CheckedContinuation<Void, Never>?

    func runPM2(arguments: [String], settings: AppSettings) async throws -> CommandResult {
        callCount += 1
        let call = callCount
        if call == 1 {
            await withCheckedContinuation { continuation in
                firstContinuation = continuation
            }
        } else if call == 2 {
            await withCheckedContinuation { continuation in
                secondContinuation = continuation
            }
        }
        return CommandResult(stdout: "", stderr: "", exitCode: 0)
    }

    func runShell(_ command: String, settings: AppSettings) async throws -> CommandResult {
        throw ShellCommandError.commandFailed(
            command: command,
            result: CommandResult(stdout: "", stderr: "Unexpected command", exitCode: 1),
            .english
        )
    }

    func readCallCount() -> Int {
        callCount
    }

    func releaseFirst() {
        firstContinuation?.resume()
        firstContinuation = nil
    }

    func releaseSecond() {
        secondContinuation?.resume()
        secondContinuation = nil
    }
}

private actor ProcessSequenceBox {
    private var callCount = 0

    func next(success: [PM2Process], failure: String) throws -> [PM2Process] {
        callCount += 1
        if callCount == 1 {
            return success
        }
        throw TestError(message: failure)
    }
}

private actor FailThenSuccessProcessSequenceBox {
    private var callCount = 0

    func next(success: [PM2Process], failure: String) throws -> [PM2Process] {
        callCount += 1
        if callCount == 1 {
            throw TestError(message: failure)
        }
        return success
    }
}

private actor DiagnosticsSequenceBox {
    private var values: [EnvironmentDiagnostics]
    private let errorAfterValues: TestError?

    init(
        values: [EnvironmentDiagnostics] = [
            EnvironmentDiagnostics(
                nodePath: "/opt/homebrew/bin/node",
                pm2Path: "/opt/homebrew/bin/pm2",
                pm2Home: nil,
                nodeVersion: "v22.0.0",
                pm2Version: "6.0.0",
                shellPath: "/bin/zsh",
                isPM2Reachable: true,
                diagnosticMessages: ["reachable"]
            )
        ],
        errorAfterValues: TestError? = TestError(message: "diagnostics failed")
    ) {
        self.values = values
        self.errorAfterValues = errorAfterValues
    }

    func next() throws -> EnvironmentDiagnostics {
        if !values.isEmpty {
            if values.count > 1 {
                return values.removeFirst()
            }
            return values.removeFirst()
        }
        if let errorAfterValues {
            throw errorAfterValues
        }
        fatalError("DiagnosticsSequenceBox exhausted without fallback error")
    }
}

private actor RefreshCallBox {
    private var call = 0

    func next() -> Int {
        call += 1
        return call
    }
}

private actor AsyncGate {
    private var waitContinuation: CheckedContinuation<Void, Never>?
    private var blockedContinuation: CheckedContinuation<Void, Never>?
    private var isBlocked = false

    func wait() async {
        isBlocked = true
        blockedContinuation?.resume()
        blockedContinuation = nil
        await withCheckedContinuation { continuation in
            waitContinuation = continuation
        }
        isBlocked = false
    }

    func waitUntilBlocked() async {
        if isBlocked {
            return
        }
        await withCheckedContinuation { continuation in
            blockedContinuation = continuation
        }
    }

    func release() {
        waitContinuation?.resume()
        waitContinuation = nil
    }
}

private struct TestError: LocalizedError {
    let message: String

    var errorDescription: String? { message }
}

private func decodeFixtureProcesses(_ json: String) throws -> [PM2Process] {
    try JSONDecoder().decode([PM2Process].self, from: Data(json.utf8))
}

private func decodeFixtureProcess(_ json: String) throws -> PM2Process {
    try JSONDecoder().decode(PM2Process.self, from: Data(json.utf8))
}

private func waitUntil(
    timeout: Duration = .seconds(1),
    pollInterval: Duration = .milliseconds(5),
    _ condition: @escaping @Sendable () async -> Bool
) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now + timeout
    while clock.now < deadline {
        if await condition() {
            return true
        }
        try? await Task.sleep(for: pollInterval)
    }
    return await condition()
}
