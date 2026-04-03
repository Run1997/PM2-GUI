import Foundation
@testable import PM2GUI

enum StubCommandOutcome {
    case success(String)
    case failure
}

actor StubShellCommandRunner: ShellCommandRunning {
    let shellResults: [String: StubCommandOutcome]

    init(shellResults: [String: StubCommandOutcome]) {
        self.shellResults = shellResults
    }

    func run(command: String, environment: [String: String], language: AppLanguage) async throws -> CommandResult {
        if let outcome = shellResults[command] {
            return try result(for: command, outcome: outcome)
        }

        throw ShellCommandError.commandFailed(
            command: command,
            result: CommandResult(stdout: "", stderr: "Unexpected command", exitCode: 1),
            .english
        )
    }

    func runPM2(arguments: [String], settings: AppSettings) async throws -> CommandResult {
        throw ShellCommandError.commandFailed(
            command: arguments.joined(separator: " "),
            result: CommandResult(stdout: "", stderr: "Not stubbed", exitCode: 1),
            .english
        )
    }

    func runShell(_ command: String, settings: AppSettings) async throws -> CommandResult {
        guard let outcome = shellResults[command] else {
            throw ShellCommandError.commandFailed(
                command: command,
                result: CommandResult(stdout: "", stderr: "Unexpected command", exitCode: 1),
                .english
            )
        }

        return try result(for: command, outcome: outcome)
    }

    private func result(for command: String, outcome: StubCommandOutcome) throws -> CommandResult {
        switch outcome {
        case .success(let stdout):
            return CommandResult(stdout: stdout, stderr: "", exitCode: 0)
        case .failure:
            throw ShellCommandError.commandFailed(
                command: command,
                result: CommandResult(stdout: "", stderr: "Command failed", exitCode: 1),
                .english
            )
        }
    }
}
