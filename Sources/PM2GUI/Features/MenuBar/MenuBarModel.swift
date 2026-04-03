import Foundation
import Observation

@MainActor
@Observable
final class MenuBarModel {
    private enum FeedbackSource {
        case refresh
        case action
    }

    struct Summary: Equatable, Sendable {
        var isReachable = false
        var totalCount = 0
        var onlineCount = 0
        var stoppedCount = 0
        var erroredCount = 0
        var primaryMessage = ""
        var lastRefreshDate: Date?
    }

    var summary = Summary()
    var processes: [PM2Process] = []
    var isRefreshing = false
    var isPerformingAction = false
    var feedback: FeedbackMessage?
    private var feedbackSource: FeedbackSource?
    private var inFlightActionCount = 0

    private let settingsProvider: @MainActor @Sendable () -> AppSettings
    private let repository: PM2Repository
    private let fetchDiagnostics: @Sendable () async throws -> EnvironmentDiagnostics
    private let fetchProcesses: @Sendable () async throws -> [PM2Process]
    private let openMainWindowHandler: @MainActor @Sendable () -> Void
    private let openSettingsHandler: @MainActor @Sendable () -> Void
    private let openLogsHandler: @MainActor @Sendable (String?) -> Void
    private var refreshGeneration: UInt64 = 0

    init(
        settingsProvider: @escaping @MainActor @Sendable () -> AppSettings,
        repository: PM2Repository,
        fetchDiagnostics: @escaping @Sendable () async throws -> EnvironmentDiagnostics,
        fetchProcesses: @escaping @Sendable () async throws -> [PM2Process],
        openMainWindow: @escaping @MainActor @Sendable () -> Void,
        openSettings: @escaping @MainActor @Sendable () -> Void,
        openLogs: @escaping @MainActor @Sendable (String?) -> Void
    ) {
        self.settingsProvider = settingsProvider
        self.repository = repository
        self.fetchDiagnostics = fetchDiagnostics
        self.fetchProcesses = fetchProcesses
        self.openMainWindowHandler = openMainWindow
        self.openSettingsHandler = openSettings
        self.openLogsHandler = openLogs
    }

    var l10n: L10n {
        L10n(language: settingsProvider().language)
    }

    func refreshIfNeeded() async {
        let staleAfter = max(2, settingsProvider().refreshIntervalSeconds)
        if let lastRefreshDate = summary.lastRefreshDate,
           Date().timeIntervalSince(lastRefreshDate) < staleAfter {
            return
        }
        await refresh()
    }

    func refresh(reportFailureFeedback: Bool = true) async {
        refreshGeneration &+= 1
        let generation = refreshGeneration
        isRefreshing = true
        defer {
            if isCurrentRefresh(generation) {
                isRefreshing = false
            }
        }

        let previousSummary = summary
        let previousProcesses = processes
        let hasSuccessfulSnapshot = previousSummary.isReachable && previousSummary.lastRefreshDate != nil

        let diagnostics: EnvironmentDiagnostics
        do {
            diagnostics = try await fetchDiagnostics()
        } catch {
            guard isCurrentRefresh(generation) else {
                return
            }
            if hasSuccessfulSnapshot {
                processes = previousProcesses
                summary = previousSummary
            } else {
                processes = []
                summary = Summary(
                    isReachable: false,
                    primaryMessage: error.localizedDescription,
                    lastRefreshDate: nil
                )
            }
            if reportFailureFeedback {
                setFeedback(
                    FeedbackMessage(
                        kind: .error,
                        title: l10n.diagnosticsFailed,
                        message: error.localizedDescription
                    ),
                    source: .refresh
                )
            }
            return
        }

        guard isCurrentRefresh(generation) else {
            return
        }

        guard diagnostics.isPM2Reachable else {
            processes = []
            summary = Summary(
                isReachable: false,
                primaryMessage: diagnostics.primaryMessage,
                lastRefreshDate: nil
            )
            if feedbackSource == .refresh, feedback?.kind == .error {
                feedback = nil
                feedbackSource = nil
            }
            return
        }

        do {
            let fetched = try await fetchProcesses()
            guard isCurrentRefresh(generation) else {
                return
            }
            let sorted = fetched.sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
            processes = sorted
            summary = buildReachableSummary(for: sorted)
            if feedbackSource == .refresh, feedback?.kind == .error {
                feedback = nil
                feedbackSource = nil
            }
        } catch {
            guard isCurrentRefresh(generation) else {
                return
            }
            if hasSuccessfulSnapshot {
                processes = previousProcesses
                summary = previousSummary
            } else {
                processes = []
                summary = Summary(
                    isReachable: true,
                    primaryMessage: l10n.processRefreshFailed,
                    lastRefreshDate: nil
                )
            }
            if reportFailureFeedback {
                setFeedback(
                    FeedbackMessage(
                        kind: .error,
                        title: l10n.processRefreshFailed,
                        message: error.localizedDescription
                    ),
                    source: .refresh
                )
            }
        }
    }

    func perform(_ action: PM2ProcessAction, on process: PM2Process) async {
        beginAction()
        defer { endAction() }

        let settings = settingsProvider()
        let l10n = L10n(language: settings.language)

        do {
            try await repository.perform(action, on: process, settings: settings)
            setFeedback(
                FeedbackMessage(
                    kind: .success,
                    title: l10n.actionComplete(l10n.actionTitle(action)),
                    message: l10n.processUpdatedSuccessfully(process.name)
                ),
                source: .action
            )
            await refresh(reportFailureFeedback: false)
        } catch {
            setFeedback(
                FeedbackMessage(
                    kind: .error,
                    title: l10n.actionFailed(l10n.actionTitle(action)),
                    message: error.localizedDescription
                ),
                source: .action
            )
        }
    }

    func openMainWindow() {
        openMainWindowHandler()
    }

    func openSettings() {
        openSettingsHandler()
    }

    func openLogs(for processID: String?) {
        openLogsHandler(processID)
    }

    func savePM2State() async {
        beginAction()
        defer { endAction() }

        let settings = settingsProvider()
        let l10n = L10n(language: settings.language)

        do {
            try await repository.saveState(settings: settings)
            setFeedback(
                FeedbackMessage(
                    kind: .success,
                    title: l10n.pm2SaveComplete,
                    message: l10n.pm2SaveMessage
                ),
                source: .action
            )
        } catch {
            setFeedback(
                FeedbackMessage(
                    kind: .error,
                    title: l10n.pm2SaveFailed,
                    message: error.localizedDescription
                ),
                source: .action
            )
        }
    }

    func resurrectPM2State() async {
        beginAction()
        defer { endAction() }

        let settings = settingsProvider()
        let l10n = L10n(language: settings.language)

        do {
            try await repository.resurrectState(settings: settings)
            setFeedback(
                FeedbackMessage(
                    kind: .success,
                    title: l10n.pm2ResurrectComplete,
                    message: l10n.pm2ResurrectMessage
                ),
                source: .action
            )
            await refresh(reportFailureFeedback: false)
        } catch {
            setFeedback(
                FeedbackMessage(
                    kind: .error,
                    title: l10n.pm2ResurrectFailed,
                    message: error.localizedDescription
                ),
                source: .action
            )
        }
    }

    func showStartupHint() async {
        beginAction()
        defer { endAction() }

        let settings = settingsProvider()
        let l10n = L10n(language: settings.language)

        do {
            let startupHint = try await repository.fetchStartupHint(settings: settings)
            setFeedback(
                FeedbackMessage(
                    kind: .success,
                    title: l10n.showStartupHint,
                    message: startupHint
                ),
                source: .action
            )
        } catch {
            setFeedback(
                FeedbackMessage(
                    kind: .error,
                    title: l10n.startupHintFailed,
                    message: error.localizedDescription
                ),
                source: .action
            )
        }
    }

    private func buildReachableSummary(for processes: [PM2Process]) -> Summary {
        var onlineCount = 0
        var stoppedCount = 0
        var erroredCount = 0

        for process in processes {
            switch process.status {
            case .online:
                onlineCount += 1
            case .stopped:
                stoppedCount += 1
            case .errored:
                erroredCount += 1
            default:
                break
            }
        }

        return Summary(
            isReachable: true,
            totalCount: processes.count,
            onlineCount: onlineCount,
            stoppedCount: stoppedCount,
            erroredCount: erroredCount,
            primaryMessage: l10n.pm2ReachableSummary,
            lastRefreshDate: .now
        )
    }

    private func isCurrentRefresh(_ generation: UInt64) -> Bool {
        generation == refreshGeneration
    }

    private func beginAction() {
        inFlightActionCount += 1
        isPerformingAction = inFlightActionCount > 0
    }

    private func endAction() {
        inFlightActionCount = max(0, inFlightActionCount - 1)
        isPerformingAction = inFlightActionCount > 0
    }

    private func setFeedback(_ message: FeedbackMessage, source: FeedbackSource) {
        feedback = message
        feedbackSource = source
    }
}
