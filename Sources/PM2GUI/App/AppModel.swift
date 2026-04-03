import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class AppModel {
    var selectedSidebar: SidebarItem = .processes
    var settings: AppSettings
    var diagnostics = EnvironmentDiagnostics.empty
    var processes: [PM2Process] = []
    var selectedProcessID: String?
    var selectedLogProcessID: String?
    var selectedLogKind: PM2LogKind = .stdout
    var logText = ""
    var logFilter = ""
    var isLoadingProcesses = false
    var isLoadingLogs = false
    var isPerformingAction = false
    var feedback: FeedbackMessage?

    private let repository: PM2Repository
    private let saveSettingsStore: @Sendable (AppSettings) -> Void
    private let feedbackDismissDelay: @Sendable (FeedbackMessage.Kind) -> Duration?
    private let activateApplication: @Sendable () -> Void
    private var feedbackDismissTask: Task<Void, Never>?
    private var processRefreshTask: Task<Void, Never>?

    init(
        settings: AppSettings = AppSettingsStore.load(),
        repository: PM2Repository = PM2Repository(),
        saveSettings: @escaping @Sendable (AppSettings) -> Void = { AppSettingsStore.save($0) },
        feedbackDismissDelay: @escaping @Sendable (FeedbackMessage.Kind) -> Duration? = { $0.autoDismissDelay },
        activateApplication: @escaping @Sendable () -> Void = {
            DispatchQueue.main.async {
                NSApp.setActivationPolicy(.regular)
                NSApp.activate(ignoringOtherApps: true)
            }
        }
    ) {
        self.settings = settings
        self.repository = repository
        self.saveSettingsStore = saveSettings
        self.feedbackDismissDelay = feedbackDismissDelay
        self.activateApplication = activateApplication
    }

    var selectedProcess: PM2Process? {
        guard let selectedProcessID else {
            return processes.first
        }
        return processes.first(where: { $0.id == selectedProcessID })
    }

    var l10n: L10n {
        L10n(language: settings.language)
    }

    var selectedLogProcess: PM2Process? {
        if let selectedLogProcessID,
           let process = processes.first(where: { $0.id == selectedLogProcessID }) {
            return process
        }
        return selectedProcess ?? processes.first
    }

    var filteredLogText: String {
        guard !logFilter.isEmpty else {
            return logText
        }
        let lines = logText.split(separator: "\n", omittingEmptySubsequences: false)
        return lines
            .filter { $0.localizedCaseInsensitiveContains(logFilter) }
            .joined(separator: "\n")
    }

    var lastErrorMessage: String? {
        guard feedback?.kind == .error else {
            return nil
        }
        return feedback?.message
    }

    var bannerFeedback: FeedbackMessage? {
        if let feedback {
            return feedback
        }
        if !diagnostics.isPM2Reachable {
            return FeedbackMessage(kind: .warning, title: l10n.pm2Diagnostics, message: diagnostics.primaryMessage)
        }
        return nil
    }

    func start() async {
        await autoConfigurePM2IfNeeded()
        await refreshAll()
        startProcessPolling()
    }

    func startProcessPolling() {
        processRefreshTask?.cancel()
        processRefreshTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(settings.refreshIntervalSeconds))
                await refreshAll()
            }
        }
    }

    func stopProcessPolling() {
        processRefreshTask?.cancel()
        processRefreshTask = nil
    }

    func refreshAll() async {
        await refreshDiagnostics()
        guard diagnostics.isPM2Reachable else {
            processes = []
            logText = ""
            return
        }
        await refreshProcesses()
    }

    func refreshDiagnostics() async {
        do {
            diagnostics = try await repository.fetchEnvironmentDiagnostics(settings: settings)
        } catch {
            diagnostics = EnvironmentDiagnostics(
                nodePath: nil,
                pm2Path: settings.pm2BinaryPath,
                pm2Home: settings.pm2HomePath,
                nodeVersion: nil,
                pm2Version: nil,
                shellPath: "/bin/zsh",
                isPM2Reachable: false,
                diagnosticMessages: [error.localizedDescription]
            )
            setFeedback(.error, title: l10n.diagnosticsFailed, message: error.localizedDescription)
        }
    }

    func refreshProcesses() async {
        isLoadingProcesses = true
        defer { isLoadingProcesses = false }

        do {
            let fetched = try await repository.fetchProcesses(settings: settings)
            processes = fetched.sorted(by: { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending })
            reconcileSelection()
        } catch {
            processes = []
            setFeedback(.error, title: l10n.processRefreshFailed, message: error.localizedDescription)
        }
    }

    func perform(_ action: PM2ProcessAction, on process: PM2Process) async {
        isPerformingAction = true
        defer { isPerformingAction = false }

        do {
            try await repository.perform(action, on: process, settings: settings)
            setFeedback(.success, title: l10n.actionComplete(l10n.actionTitle(action)), message: l10n.processUpdatedSuccessfully(process.name))
            await refreshAll()
        } catch {
            setFeedback(.error, title: l10n.actionFailed(l10n.actionTitle(action)), message: error.localizedDescription)
        }
    }

    func refreshLogs() async {
        guard let target = selectedLogProcess else {
            logText = ""
            return
        }

        isLoadingLogs = true
        defer { isLoadingLogs = false }

        do {
            logText = try await repository.fetchLogs(
                for: target,
                kind: selectedLogKind,
                lines: settings.logTailLineCount,
                settings: settings
            )
        } catch {
            logText = ""
            setFeedback(.error, title: l10n.logRefreshFailed, message: error.localizedDescription)
        }
    }

    func runLogsLoop() async {
        await refreshLogs()
        guard settings.autoRefreshLogs else {
            return
        }

        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            await refreshLogs()
        }
    }

    func openMainWindowFromMenuBar() {
        selectedSidebar = .processes
        activateApplication()
    }

    func openProcessesFromMenuBar() {
        openMainWindowFromMenuBar()
    }

    func openSettingsFromMenuBar() {
        selectedSidebar = .settings
        activateApplication()
    }

    func openLogsFromMenuBar(for processID: String?) {
        if let processID {
            selectedProcessID = processID
            selectedLogProcessID = processID
        }
        selectedSidebar = .logs
        activateApplication()
    }

    func flushLogs() async {
        do {
            try await repository.flushLogs(settings: settings)
            setFeedback(.success, title: l10n.logsFlushed, message: l10n.logsFlushedMessage)
            await refreshLogs()
        } catch {
            setFeedback(.error, title: l10n.flushFailed, message: error.localizedDescription)
        }
    }

    func startScript(at path: String) async {
        do {
            try await repository.startScript(at: path, settings: settings)
            setFeedback(.success, title: l10n.startComplete, message: l10n.started(URL(fileURLWithPath: path).lastPathComponent))
            await refreshAll()
        } catch {
            setFeedback(.error, title: l10n.startFailed, message: error.localizedDescription)
        }
    }

    func startApp(request: StartRequest) async {
        do {
            try await repository.startApp(request: request, settings: settings)
            setFeedback(.success, title: l10n.startComplete, message: l10n.started(request.trimmedName ?? URL(fileURLWithPath: request.scriptPath).lastPathComponent))
            await refreshAll()
        } catch {
            setFeedback(.error, title: l10n.startFailed, message: error.localizedDescription)
        }
    }

    func importEcosystem(at path: String) async {
        do {
            try await repository.importEcosystem(at: path, settings: settings)
            setFeedback(.success, title: l10n.importComplete, message: l10n.importedEcosystem)
            await refreshAll()
        } catch {
            setFeedback(.error, title: l10n.importFailed, message: error.localizedDescription)
        }
    }

    func savePM2State() async {
        do {
            try await repository.saveState(settings: settings)
            setFeedback(.success, title: l10n.pm2SaveComplete, message: l10n.pm2SaveMessage)
        } catch {
            setFeedback(.error, title: l10n.pm2SaveFailed, message: error.localizedDescription)
        }
    }

    func resurrectPM2State() async {
        do {
            try await repository.resurrectState(settings: settings)
            setFeedback(.success, title: l10n.pm2ResurrectComplete, message: l10n.pm2ResurrectMessage)
            await refreshAll()
        } catch {
            setFeedback(.error, title: l10n.pm2ResurrectFailed, message: error.localizedDescription)
        }
    }

    func fetchStartupCommand() async -> String {
        do {
            return try await repository.fetchStartupHint(settings: settings)
        } catch {
            setFeedback(.error, title: l10n.startupHintFailed, message: error.localizedDescription)
            return ""
        }
    }

    func autoConfigurePM2IfNeeded() async {
        guard settings.pm2BinaryPath.trimmedNonEmpty == nil else {
            return
        }

        guard let discoveredPath = await repository.discoverPM2BinaryPath(settings: settings) else {
            return
        }

        settings.pm2BinaryPath = discoveredPath
        saveSettingsStore(settings)
        setFeedback(.success, title: l10n.settingsSaved, message: l10n.pm2AutoConfiguredMessage(path: discoveredPath))
    }

    func saveSettings() async {
        saveSettingsStore(settings)
        setFeedback(.success, title: l10n.settingsSaved, message: l10n.settingsSavedMessage)
        await refreshAll()
        startProcessPolling()
    }

    func clearFeedback() {
        feedbackDismissTask?.cancel()
        feedbackDismissTask = nil
        feedback = nil
    }

    private func reconcileSelection() {
        if selectedProcessID == nil {
            selectedProcessID = processes.first?.id
        } else if let selectedProcessID,
                  !processes.contains(where: { $0.id == selectedProcessID }) {
            self.selectedProcessID = processes.first?.id
        }

        if selectedLogProcessID == nil {
            selectedLogProcessID = selectedProcessID
        } else if let selectedLogProcessID,
                  !processes.contains(where: { $0.id == selectedLogProcessID }) {
            self.selectedLogProcessID = selectedProcessID
        }
    }

    private func setFeedback(_ kind: FeedbackMessage.Kind, title: String, message: String) {
        let nextFeedback = FeedbackMessage(kind: kind, title: title, message: message)

        feedbackDismissTask?.cancel()
        feedbackDismissTask = nil
        feedback = nextFeedback

        guard let delay = feedbackDismissDelay(kind) else {
            return
        }

        feedbackDismissTask = Task {
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else {
                return
            }
            if feedback == nextFeedback {
                feedback = nil
            }
            feedbackDismissTask = nil
        }
    }
}
