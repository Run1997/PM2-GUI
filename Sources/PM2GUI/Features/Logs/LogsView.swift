import SwiftUI

struct LogsView: View {
    @Environment(AppModel.self) private var model
    @State private var isConfirmingFlush = false

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            Divider()
            logsEditor
        }
        .task(id: taskID) {
            await model.runLogsLoop()
        }
        .alert(model.l10n.flushLogsTitle, isPresented: $isConfirmingFlush) {
            Button(model.l10n.cancel, role: .cancel) {}
            Button(model.l10n.flushLogs, role: .destructive) {
                Task {
                    await model.flushLogs()
                }
            }
        } message: {
            Text(model.l10n.flushLogsDescription)
        }
    }

    private var toolbar: some View {
        HStack(spacing: 12) {
            Picker(model.l10n.process, selection: selectedLogProcessID) {
                ForEach(model.processes) { process in
                    Text(process.name).tag(Optional.some(process.id))
                }
            }
            .frame(minWidth: 240)

            Picker(model.l10n.stream, selection: logKind) {
                ForEach(PM2LogKind.allCases) { kind in
                    Text(kind.title(language: model.settings.language)).tag(kind)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 180)

            TextField(model.l10n.filterLogs, text: logFilter)
                .textFieldStyle(.roundedBorder)

            Spacer()

            Toggle(model.l10n.autoRefresh, isOn: autoRefreshLogs)
                .toggleStyle(.switch)

            Button(model.l10n.refresh) {
                Task {
                    await model.refreshLogs()
                }
            }

            Button(model.l10n.flushLogs) {
                isConfirmingFlush = true
            }
        }
        .padding(16)
    }

    private var logsEditor: some View {
        TextEditor(text: .constant(model.filteredLogText))
            .font(.system(.body, design: .monospaced))
            .scrollContentBackground(.hidden)
            .padding(12)
            .background(Color.black.opacity(0.92))
            .foregroundStyle(Color.green.opacity(0.92))
            .overlay(alignment: .topTrailing) {
                if model.isLoadingLogs {
                    ProgressView()
                        .controlSize(.small)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial, in: Capsule())
                        .padding(12)
                }
            }
    }

    private var taskID: String {
        [
            model.selectedLogProcess?.id ?? "none",
            model.selectedLogKind.rawValue,
            String(model.settings.logTailLineCount),
            String(model.settings.autoRefreshLogs)
        ].joined(separator: ":")
    }

    private var selectedLogProcessID: Binding<String?> {
        Binding(
            get: { model.selectedLogProcess?.id },
            set: { model.selectedLogProcessID = $0 }
        )
    }

    private var logKind: Binding<PM2LogKind> {
        Binding(
            get: { model.selectedLogKind },
            set: { model.selectedLogKind = $0 }
        )
    }

    private var logFilter: Binding<String> {
        Binding(
            get: { model.logFilter },
            set: { model.logFilter = $0 }
        )
    }

    private var autoRefreshLogs: Binding<Bool> {
        Binding(
            get: { model.settings.autoRefreshLogs },
            set: { model.settings.autoRefreshLogs = $0 }
        )
    }
}
