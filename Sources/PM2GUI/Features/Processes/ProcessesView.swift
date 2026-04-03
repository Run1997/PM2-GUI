import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ProcessesView: View {
    @Environment(AppModel.self) private var model
    @State private var isShowingStartSheet = false

    var body: some View {
        HSplitView {
            VStack(spacing: 0) {
                toolbar
                Divider()
                processList
            }
            .frame(minWidth: 640, idealWidth: 760)

            VStack(spacing: 0) {
                ProcessDetailView(process: model.selectedProcess)
            }
            .frame(minWidth: 320, idealWidth: 380)
        }
        .sheet(isPresented: $isShowingStartSheet) {
            StartAppSheet(isPresented: $isShowingStartSheet)
                .environment(model)
        }
    }

    private var toolbar: some View {
        HStack(spacing: 12) {
            Button(model.l10n.refresh) {
                Task {
                    await model.refreshAll()
                }
            }
            .keyboardShortcut("r", modifiers: [.command])

            Button(model.l10n.startScript) {
                isShowingStartSheet = true
            }

            Button(model.l10n.importEcosystem) {
                chooseFile(allowedContentTypes: nil) { url in
                    Task {
                        await model.importEcosystem(at: url.path)
                    }
                }
            }

            Spacer()

            if model.isLoadingProcesses {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .padding(16)
    }

    private var processList: some View {
        List(selection: processSelection) {
            if model.processes.isEmpty {
                ContentUnavailableView(
                    model.l10n.noPM2Processes,
                    systemImage: "shippingbox",
                    description: Text(model.l10n.noPM2ProcessesDescription)
                )
            } else {
                ForEach(model.processes) { process in
                    ProcessRowView(process: process)
                        .tag(process.id)
                }
            }
        }
        .listStyle(.inset(alternatesRowBackgrounds: true))
    }

    private var processSelection: Binding<String?> {
        Binding(
            get: { model.selectedProcessID },
            set: { model.selectedProcessID = $0 }
        )
    }

    private func chooseFile(allowedContentTypes: [UTType]?, action: @escaping (URL) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        if let allowedContentTypes {
            panel.allowedContentTypes = allowedContentTypes
        }

        if panel.runModal() == .OK, let url = panel.url {
            action(url)
        }
    }
}

private struct StartAppSheet: View {
    @Environment(AppModel.self) private var model
    @Binding var isPresented: Bool
    @State private var request = StartRequest.empty
    @State private var localError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(model.l10n.startNewApp)
                .font(.title2.weight(.semibold))

            GroupBox {
                VStack(alignment: .leading, spacing: 12) {
                    fieldLabel(model.l10n.name)
                    TextField("", text: $request.name)

                    fieldLabel(model.l10n.scriptPath)
                    HStack {
                        TextField("", text: $request.scriptPath, prompt: Text(model.l10n.scriptPathPrompt))
                        Button(model.l10n.browse) {
                            chooseFile { url in
                                request.scriptPath = url.path
                                if request.workingDirectory.trimmedNonEmpty == nil {
                                    request.workingDirectory = url.deletingLastPathComponent().path
                                }
                                if request.name.trimmedNonEmpty == nil {
                                    request.name = url.deletingPathExtension().lastPathComponent
                                }
                            }
                        }
                    }

                    fieldLabel(model.l10n.workingDirectory)
                    HStack {
                        TextField("", text: $request.workingDirectory)
                        Button(model.l10n.browse) {
                            chooseDirectory { url in
                                request.workingDirectory = url.path
                            }
                        }
                    }

                    fieldLabel(model.l10n.interpreter)
                    TextField("", text: $request.interpreter, prompt: Text(model.l10n.interpreterPrompt))

                    fieldLabel(model.l10n.arguments)
                    TextField("", text: $request.argumentsText, prompt: Text(model.l10n.argumentsPrompt))

                    Stepper(model.l10n.instances(request.instances), value: $request.instances, in: 1 ... 32)
                    Toggle(model.l10n.watchForFileChanges, isOn: $request.watch)
                }
                .textFieldStyle(.roundedBorder)
                .padding(2)
            }

            if let localError {
                Text(localError)
                    .foregroundStyle(.red)
                    .font(.subheadline)
            }

            Text(model.l10n.startSheetHint)
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack {
                Spacer()
                Button(model.l10n.cancel) {
                    isPresented = false
                }
                Button(model.l10n.start) {
                    Task {
                        await submit()
                    }
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(width: 620)
    }

    private func fieldLabel(_ title: String) -> some View {
        Text(title)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.secondary)
    }

    @MainActor
    private func submit() async {
        guard request.trimmedScriptPath != nil else {
            localError = model.l10n.selectScriptPathFirst
            return
        }

        localError = nil
        await model.startApp(request: request)
        if model.lastErrorMessage == nil {
            isPresented = false
        } else {
            localError = model.lastErrorMessage
        }
    }

    private func chooseFile(action: @escaping (URL) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK, let url = panel.url {
            action(url)
        }
    }

    private func chooseDirectory(action: @escaping (URL) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK, let url = panel.url {
            action(url)
        }
    }
}

private struct ProcessRowView: View {
    @Environment(AppModel.self) private var model
    let process: PM2Process

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(process.name)
                    .font(.headline)
                Text(process.environment.execPath ?? model.l10n.unknownScriptPath)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            StatusBadge(status: process.status)
            MetricPill(title: model.l10n.cpu, value: "\(Int(process.cpu))%")
            MetricPill(title: model.l10n.memory, value: Formatters.bytesString(from: process.memoryBytes))
            MetricPill(title: model.l10n.restarts, value: "\(process.restartCount)")
        }
        .padding(.vertical, 6)
    }
}

private struct ProcessDetailView: View {
    @Environment(AppModel.self) private var model
    @State private var pendingAction: PM2ProcessAction?
    let process: PM2Process?

    var body: some View {
        if let process {
            ScrollView {
                detailContent(for: process)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
            .alert(
                pendingAction.map { model.l10n.confirmationTitle($0, process: process.name) } ?? "",
                isPresented: pendingActionPresented,
                presenting: pendingAction
            ) { action in
                Button(model.l10n.cancel, role: .cancel) {
                    pendingAction = nil
                }
                Button(model.l10n.actionTitle(action), role: action.isDestructive ? .destructive : nil) {
                    Task {
                        await model.perform(action, on: process)
                        pendingAction = nil
                    }
                }
            } message: { action in
                Text(model.l10n.confirmationMessage(action, process: process.name))
            }
        } else {
            ContentUnavailableView(
                model.l10n.selectProcess,
                systemImage: "sidebar.right",
                description: Text(model.l10n.selectProcessDescription)
            )
        }
    }

    @ViewBuilder
    private func detailContent(for process: PM2Process) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(process.name)
                    .font(.title2.weight(.semibold))
                Text(process.environment.execPath ?? model.l10n.unknownExecutablePath)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(model.l10n.actions)
                    .font(.headline)
                HStack {
                    ForEach(PM2ProcessAction.allCases, id: \.self) { action in
                        actionButton(action, process: process)
                    }
                }
            }

            infoSection(title: model.l10n.runtime, rows: [
                (model.l10n.status, process.status.title(language: model.settings.language)),
                (model.l10n.uptime, uptimeText(for: process)),
                (model.l10n.execMode, process.environment.execMode ?? model.l10n.unknown),
                (model.l10n.instancesLabel, process.environment.instances.map(String.init) ?? model.l10n.unknown),
                (model.l10n.watch, process.environment.watch ? model.l10n.enabled : model.l10n.disabled)
            ])

            infoSection(title: model.l10n.paths, rows: [
                (model.l10n.workingDirectory, process.environment.cwd ?? model.l10n.unknown),
                (model.l10n.script, process.environment.execPath ?? model.l10n.unknown)
            ])
        }
    }

    @ViewBuilder
    private func actionButton(_ action: PM2ProcessAction, process: PM2Process) -> some View {
        if action.isDestructive {
            Button(model.l10n.actionTitle(action), role: .destructive) {
                trigger(action, for: process)
            }
            .disabled(model.isPerformingAction)
        } else {
            Button(model.l10n.actionTitle(action)) {
                trigger(action, for: process)
            }
            .disabled(model.isPerformingAction)
        }
    }

    private func infoSection(title: String, rows: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            ForEach(rows, id: \.0) { row in
                VStack(alignment: .leading, spacing: 4) {
                    Text(row.0)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(row.1)
                        .textSelection(.enabled)
                }
            }
        }
    }

    private func uptimeText(for process: PM2Process) -> String {
        guard let uptime = process.uptime else {
            return model.l10n.unknown
        }
        return Formatters.relativeString(since: uptime)
    }

    private var pendingActionPresented: Binding<Bool> {
        Binding(
            get: { pendingAction != nil },
            set: { newValue in
                if !newValue {
                    pendingAction = nil
                }
            }
        )
    }

    private func trigger(_ action: PM2ProcessAction, for process: PM2Process) {
        if action.requiresConfirmation {
            pendingAction = action
            return
        }

        Task {
            await model.perform(action, on: process)
        }
    }
}

private struct StatusBadge: View {
    @Environment(AppModel.self) private var model
    let status: PM2ProcessStatus

    var body: some View {
        Text(status.title(language: model.settings.language))
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.16))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }

    private var color: Color {
        switch status {
        case .online:
            return .green
        case .stopped:
            return .secondary
        case .errored:
            return .red
        case .launching, .oneLaunchStatus:
            return .orange
        case .unknown:
            return .blue
        }
    }
}

private struct MetricPill: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.monospacedDigit())
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
