import Foundation

struct CommandResult: Sendable {
    let stdout: String
    let stderr: String
    let exitCode: Int32
}

protocol ShellCommandRunning: Sendable {
    func runPM2(arguments: [String], settings: AppSettings) async throws -> CommandResult
    func runShell(_ command: String, settings: AppSettings) async throws -> CommandResult
}

enum ShellCommandError: LocalizedError {
    case binaryNotFound(String, AppLanguage)
    case commandFailed(command: String, result: CommandResult, AppLanguage)
    case launchFailed(String, AppLanguage)

    var errorDescription: String? {
        switch self {
        case .binaryNotFound(let path, let language):
            return "\(L10n(language: language).binaryNotFoundPrefix) \(path)."
        case .commandFailed(let command, let result, let language):
            let details = result.stderr.isEmpty ? result.stdout.trimmingCharacters(in: .whitespacesAndNewlines) : result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            if details.isEmpty {
                return "\(L10n(language: language).commandFailedPrefix) \(command)"
            }
            return "\(L10n(language: language).commandFailedPrefix) \(command)\n\(details)"
        case .launchFailed(let command, let language):
            return "\(L10n(language: language).failedToLaunchPrefix) \(command)"
        }
    }
}

actor ShellCommandRunner: ShellCommandRunning {
    func run(command: String, environment: [String: String] = ProcessInfo.processInfo.environment, language: AppLanguage = .english) async throws -> CommandResult {
        try await Task.detached(priority: .userInitiated) {
            let process = Process()
            let stdoutPipe = Pipe()
            let stderrPipe = Pipe()

            process.executableURL = URL(fileURLWithPath: "/bin/zsh")
            process.arguments = ["-lc", command]
            process.environment = environment
            process.standardOutput = stdoutPipe
            process.standardError = stderrPipe

            do {
                try process.run()
            } catch {
                throw ShellCommandError.launchFailed(command, language)
            }

            process.waitUntilExit()

            let stdoutData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
            let stderrData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
            let stdout = String(decoding: stdoutData, as: UTF8.self)
            let stderr = String(decoding: stderrData, as: UTF8.self)
            let result = CommandResult(stdout: stdout, stderr: stderr, exitCode: process.terminationStatus)

            guard result.exitCode == 0 else {
                throw ShellCommandError.commandFailed(command: command, result: result, language)
            }

            return result
        }.value
    }

    func runPM2(arguments: [String], settings: AppSettings) async throws -> CommandResult {
        if let configuredPath = settings.pm2BinaryPath.trimmedNonEmpty,
           !FileManager.default.isExecutableFile(atPath: configuredPath) {
            throw ShellCommandError.binaryNotFound(configuredPath, settings.language)
        }

        let executable = settings.pm2BinaryPath.trimmedNonEmpty ?? "pm2"
        let command = ([shellQuote(executable)] + arguments.map(shellQuote)).joined(separator: " ")
        return try await run(command: command, environment: environment(for: settings), language: settings.language)
    }

    func runShell(_ command: String, settings: AppSettings) async throws -> CommandResult {
        try await run(command: command, environment: environment(for: settings), language: settings.language)
    }

    private func environment(for settings: AppSettings) -> [String: String] {
        var environment = ProcessInfo.processInfo.environment
        var pathComponents = environment["PATH"]?.split(separator: ":").map(String.init) ?? []

        if let pm2BinaryPath = settings.pm2BinaryPath.trimmedNonEmpty {
            pathComponents.insert(URL(fileURLWithPath: pm2BinaryPath).deletingLastPathComponent().path, at: 0)
        }
        if let nodeBinaryPath = settings.nodeBinaryPath.trimmedNonEmpty {
            pathComponents.insert(URL(fileURLWithPath: nodeBinaryPath).deletingLastPathComponent().path, at: 0)
        }

        if !pathComponents.isEmpty {
            environment["PATH"] = Array(NSOrderedSet(array: pathComponents)).compactMap { $0 as? String }.joined(separator: ":")
        }

        if let pm2HomePath = settings.pm2HomePath.trimmedNonEmpty {
            environment["PM2_HOME"] = pm2HomePath
        }

        return environment
    }
}
