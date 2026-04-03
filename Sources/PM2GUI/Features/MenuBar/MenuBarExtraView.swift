import Observation
import SwiftUI

struct MenuBarExtraView: View {
    private static let mainWindowID = "main"

    @Environment(\.openWindow) private var openWindow
    @Bindable var model: MenuBarModel

    private let maxVisibleProcesses = 6

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            summarySection
            Divider()
            globalActionsSection
            Divider()
            processSection
            if let feedback = model.feedback {
                Divider()
                feedbackSection(feedback)
            }
        }
        .padding(12)
        .frame(width: 360)
        .task {
            await model.refreshIfNeeded()
        }
    }

    private var summarySection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(summaryTitle)
                    .font(.headline)
                    .lineLimit(1)
                Spacer()
                if model.isRefreshing {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            if let summaryHeadline {
                Text(summaryHeadline)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Text(countSummaryText)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            if let lastRefreshDate = model.summary.lastRefreshDate {
                Text("\(model.l10n.lastUpdated): \(Formatters.relativeString(since: lastRefreshDate))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var globalActionsSection: some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 6) {
            GridRow {
                actionButton(model.l10n.refresh) {
                    Task { await model.refresh() }
                }
                actionButton(model.l10n.pm2Save) {
                    Task { await model.savePM2State() }
                }
            }
            GridRow {
                actionButton(model.l10n.pm2Resurrect) {
                    Task { await model.resurrectPM2State() }
                }
                actionButton(model.l10n.openMainWindow) {
                    openWindow(id: Self.mainWindowID)
                    model.openMainWindow()
                }
            }
        }
    }

    private var processSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(model.l10n.processes)
                .font(.subheadline.weight(.semibold))

            if model.processes.isEmpty {
                Text(model.l10n.noPM2Processes)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(model.processes.prefix(maxVisibleProcesses)) { process in
                    ProcessCompactRow(
                        process: process,
                        l10n: model.l10n,
                        isBusy: model.isPerformingAction,
                        onAction: { action in
                            Task { await model.perform(action, on: process) }
                        },
                        onOpenLogs: {
                            openWindow(id: Self.mainWindowID)
                            model.openLogs(for: process.id)
                        }
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func feedbackSection(_ feedback: FeedbackMessage) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: feedback.kind.iconName)
                .foregroundStyle(feedback.kind.tint)
                .font(.caption)
                .padding(.top, 1)

            VStack(alignment: .leading, spacing: 2) {
                Text(feedback.title)
                    .font(.caption.weight(.semibold))
                Text(feedback.message)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(feedback.kind.background, in: RoundedRectangle(cornerRadius: 8))
    }

    private func actionButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .buttonStyle(.bordered)
            .controlSize(.small)
            .frame(maxWidth: .infinity, alignment: .leading)
            .disabled(model.isPerformingAction || model.isRefreshing)
    }

    private var summaryTitle: String {
        if model.summary.isReachable {
            return model.l10n.processCountSummary(total: model.summary.totalCount)
        }
        return model.l10n.menuBarUnavailable
    }

    private var summaryHeadline: String? {
        guard !model.summary.isReachable else {
            return nil
        }
        return model.summary.primaryMessage.trimmedNonEmpty ?? model.l10n.menuBarUnavailable
    }

    private var countSummaryText: String {
        if model.summary.isReachable {
            return [
                "\(model.l10n.online) \(model.summary.onlineCount)",
                "\(model.l10n.stopped) \(model.summary.stoppedCount)",
                "\(model.l10n.errored) \(model.summary.erroredCount)"
            ].joined(separator: " · ")
        }
        return model.l10n.processCountSummary(total: model.summary.totalCount)
    }
}

private struct ProcessCompactRow: View {
    let process: PM2Process
    let l10n: L10n
    let isBusy: Bool
    let onAction: (PM2ProcessAction) -> Void
    let onOpenLogs: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Circle()
                .fill(statusColor)
                .frame(width: 7, height: 7)
                .padding(.top, 4)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(process.name)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)

                    if let statusText {
                        Text(statusText)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(uptimeDetail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Text(metricDetail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)

            Spacer()

            Menu {
                Button(l10n.actionTitle(.start)) { onAction(.start) }
                Button(l10n.actionTitle(.stop)) { onAction(.stop) }
                Button(l10n.actionTitle(.restart)) { onAction(.restart) }
                Button(l10n.actionTitle(.reload)) { onAction(.reload) }
                Divider()
                Button(l10n.openLogsInMainWindow) { onOpenLogs() }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.caption)
                    .frame(width: 18, alignment: .center)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .accessibilityLabel("\(process.name) \(l10n.actions)")
            .disabled(isBusy)
            .frame(width: 18, alignment: .trailing)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var metricDetail: String {
        [
            "\(l10n.cpu) \(Int(process.cpu))%",
            "\(l10n.memory) \(Formatters.bytesString(from: process.memoryBytes))"
        ]
        .joined(separator: " · ")
    }

    private var uptimeDetail: String {
        if let uptime = process.uptime {
            return "\(l10n.uptime): \(Formatters.relativeString(since: uptime))"
        }
        return "\(l10n.restarts): \(process.restartCount)"
    }

    private var statusText: String? {
        process.status == .online ? nil : process.status.title(language: l10n.language)
    }

    private var statusColor: Color {
        switch process.status {
        case .online:
            return .green
        case .stopped:
            return .gray
        case .errored:
            return .red
        case .launching, .oneLaunchStatus:
            return .orange
        case .unknown:
            return .secondary
        }
    }
}
