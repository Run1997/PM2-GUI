import Foundation

struct PM2Repository {
    private let runner: any ShellCommandRunning
    private let isExecutableFile: @Sendable (String) -> Bool
    private let homeDirectoryPath: String
    private let readTextFile: @Sendable (String) -> String?

    init(
        runner: any ShellCommandRunning = ShellCommandRunner(),
        isExecutableFile: @escaping @Sendable (String) -> Bool = { FileManager.default.isExecutableFile(atPath: $0) },
        homeDirectoryPath: String = NSHomeDirectory(),
        readTextFile: @escaping @Sendable (String) -> String? = { path in
            try? String(contentsOfFile: path, encoding: .utf8)
        }
    ) {
        self.runner = runner
        self.isExecutableFile = isExecutableFile
        self.homeDirectoryPath = homeDirectoryPath
        self.readTextFile = readTextFile
    }

    func fetchProcesses(settings: AppSettings) async throws -> [PM2Process] {
        let l10n = L10n(language: settings.language)
        let result = try await runner.runPM2(arguments: ["jlist"], settings: settings)
        let data = Data(result.stdout.utf8)
        do {
            return try JSONDecoder().decode([PM2Process].self, from: data)
        } catch {
            throw PM2RepositoryError.invalidJSONOutput(l10n.decodeJListFailed)
        }
    }

    func perform(_ action: PM2ProcessAction, on process: PM2Process, settings: AppSettings) async throws {
        _ = try await runner.runPM2(arguments: [action.rawValue, process.commandTarget], settings: settings)
    }

    func startScript(at path: String, settings: AppSettings) async throws {
        _ = try await runner.runPM2(arguments: ["start", path], settings: settings)
    }

    func startApp(request: StartRequest, settings: AppSettings) async throws {
        let arguments = try buildStartArguments(from: request)
        _ = try await runner.runPM2(arguments: arguments, settings: settings)
    }

    func importEcosystem(at path: String, settings: AppSettings) async throws {
        _ = try await runner.runPM2(arguments: ["start", path], settings: settings)
    }

    func fetchLogs(for process: PM2Process, kind: PM2LogKind, lines: Int, settings: AppSettings) async throws -> String {
        let result = try await runner.runPM2(
            arguments: ["logs", process.commandTarget, kind.pm2Flag, "--nostream", "--lines", String(lines)],
            settings: settings
        )
        return result.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func flushLogs(settings: AppSettings) async throws {
        _ = try await runner.runPM2(arguments: ["flush"], settings: settings)
    }

    func saveState(settings: AppSettings) async throws {
        _ = try await runner.runPM2(arguments: ["save"], settings: settings)
    }

    func resurrectState(settings: AppSettings) async throws {
        _ = try await runner.runPM2(arguments: ["resurrect"], settings: settings)
    }

    func fetchStartupHint(settings: AppSettings) async throws -> String {
        let result = try await runner.runPM2(arguments: ["startup"], settings: settings)
        return result.stdout.isEmpty ? result.stderr : result.stdout
    }

    func discoverPM2BinaryPath(settings: AppSettings) async -> String? {
        if let result = try? await runner.runShell("command -v pm2", settings: settings) {
            let resolved = result.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
            if !resolved.isEmpty {
                return resolved
            }
        }

        for candidate in ["/opt/homebrew/bin/pm2", "/usr/local/bin/pm2"] where isExecutableFile(candidate) {
            return candidate
        }

        if let nvmDefaultAlias = readTextFile("\(homeDirectoryPath)/.nvm/alias/default")?.trimmedNonEmpty {
            let candidate = "\(homeDirectoryPath)/.nvm/versions/node/\(nvmDefaultAlias)/bin/pm2"
            if isExecutableFile(candidate) {
                return candidate
            }
        }

        return nil
    }

    func fetchEnvironmentDiagnostics(settings: AppSettings) async throws -> EnvironmentDiagnostics {
        let l10n = L10n(language: settings.language)
        let nodePath = try await resolveBinary(named: "node", configuredPath: settings.nodeBinaryPath, settings: settings)
        let pm2Path = try await resolveBinary(named: "pm2", configuredPath: settings.pm2BinaryPath, settings: settings)
        let pm2Home = settings.pm2HomePath.trimmedNonEmpty ?? ProcessInfo.processInfo.environment["PM2_HOME"]

        var messages: [String] = []

        guard let pm2Path else {
            messages.append(l10n.pm2NotFoundMessage)
            return EnvironmentDiagnostics(
                nodePath: nodePath,
                pm2Path: nil,
                pm2Home: pm2Home,
                nodeVersion: nil,
                pm2Version: nil,
                shellPath: "/bin/zsh",
                isPM2Reachable: false,
                diagnosticMessages: messages
            )
        }

        let nodeVersion = try? await version(for: nodePath ?? "node", settings: settings)
        let pm2Version = try? await version(for: pm2Path, settings: settings)

        if nodePath == nil {
            messages.append(l10n.nodeNotFoundMessage)
        }
        if let pm2Version {
            messages.append(l10n.pm2AvailableMessage(path: pm2Path, version: pm2Version))
        } else {
            messages.append(l10n.pm2VersionUnknownMessage(path: pm2Path))
        }

        return EnvironmentDiagnostics(
            nodePath: nodePath,
            pm2Path: pm2Path,
            pm2Home: pm2Home,
            nodeVersion: nodeVersion,
            pm2Version: pm2Version,
            shellPath: "/bin/zsh",
            isPM2Reachable: true,
            diagnosticMessages: messages
        )
    }

    private func resolveBinary(named name: String, configuredPath: String?, settings: AppSettings) async throws -> String? {
        let l10n = L10n(language: settings.language)
        if let configuredPath = configuredPath.trimmedNonEmpty {
            guard isExecutableFile(configuredPath) else {
                throw PM2RepositoryError.invalidConfiguration(l10n.invalidConfiguredPath(name: name, path: configuredPath))
            }
            return configuredPath
        }

        let result = try? await runner.runShell("command -v \(name)", settings: settings)
        let resolved = result?.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        return resolved?.isEmpty == false ? resolved : nil
    }

    private func version(for executable: String, settings: AppSettings) async throws -> String {
        let result = try await runner.runShell("\(shellQuote(executable)) --version", settings: settings)
        return result.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func buildStartArguments(from request: StartRequest) throws -> [String] {
        let l10n = L10n(language: .english)
        guard let scriptPath = request.trimmedScriptPath else {
            throw PM2RepositoryError.invalidConfiguration(l10n.scriptPathRequired)
        }

        var arguments = ["start", scriptPath]

        if let name = request.trimmedName {
            arguments.append(contentsOf: ["--name", name])
        }

        if let interpreter = request.trimmedInterpreter {
            arguments.append(contentsOf: ["--interpreter", interpreter])
        }

        if let workingDirectory = request.trimmedWorkingDirectory {
            arguments.append(contentsOf: ["--cwd", workingDirectory])
        }

        if request.instances > 1 {
            arguments.append(contentsOf: ["--instances", String(request.instances)])
        }

        if request.watch {
            arguments.append("--watch")
        }

        let scriptArguments = CommandArgumentParser.parse(request.argumentsText)
        if !scriptArguments.isEmpty {
            arguments.append("--")
            arguments.append(contentsOf: scriptArguments)
        }

        return arguments
    }
}

enum PM2RepositoryError: LocalizedError {
    case invalidJSONOutput(String)
    case invalidConfiguration(String)

    var errorDescription: String? {
        switch self {
        case .invalidJSONOutput(let message), .invalidConfiguration(let message):
            return message
        }
    }
}
