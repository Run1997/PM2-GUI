import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var startupHint = ""
    @State private var isConfirmingResurrect = false

    var body: some View {
        @Bindable var bindableModel = model

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                GroupBox(model.l10n.binaryPaths) {
                    VStack(alignment: .leading, spacing: 14) {
                        Picker(model.l10n.languageLabel, selection: $bindableModel.settings.language) {
                            ForEach(AppLanguage.allCases) { language in
                                Text(language.displayName).tag(language)
                            }
                        }
                        TextField(model.l10n.pm2BinaryPath, text: Binding($bindableModel.settings.pm2BinaryPath, replacingNilWith: ""))
                        TextField(model.l10n.nodeBinaryPath, text: Binding($bindableModel.settings.nodeBinaryPath, replacingNilWith: ""))
                        TextField(model.l10n.pm2HomePath, text: Binding($bindableModel.settings.pm2HomePath, replacingNilWith: ""))
                    }
                    .textFieldStyle(.roundedBorder)
                }

                GroupBox(model.l10n.behavior) {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text(model.l10n.refreshInterval)
                            Spacer()
                            Text(model.l10n.refreshIntervalValue(model.settings.refreshIntervalSeconds))
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $bindableModel.settings.refreshIntervalSeconds, in: 2 ... 10, step: 1)

                        Stepper(model.l10n.logLineCount(model.settings.logTailLineCount), value: $bindableModel.settings.logTailLineCount, in: 50 ... 1000, step: 50)
                        Toggle(model.l10n.autoRefreshLogs, isOn: $bindableModel.settings.autoRefreshLogs)
                    }
                }

                GroupBox(model.l10n.diagnostics) {
                    VStack(alignment: .leading, spacing: 10) {
                        diagnosticRow(model.l10n.pm2Reachable, model.diagnostics.isPM2Reachable ? model.l10n.yes : model.l10n.no)
                        diagnosticRow(model.l10n.pm2Path, model.diagnostics.pm2Path ?? model.l10n.notFound)
                        diagnosticRow(model.l10n.pm2Version, model.diagnostics.pm2Version ?? model.l10n.unknown)
                        diagnosticRow(model.l10n.nodePath, model.diagnostics.nodePath ?? model.l10n.notFound)
                        diagnosticRow(model.l10n.nodeVersion, model.diagnostics.nodeVersion ?? model.l10n.unknown)
                        diagnosticRow(model.l10n.pm2Home, model.diagnostics.pm2Home ?? model.l10n.default)

                        if !model.diagnostics.diagnosticMessages.isEmpty {
                            Divider()
                            ForEach(model.diagnostics.diagnosticMessages, id: \.self) { message in
                                Text(message)
                                    .font(.subheadline)
                            }
                        }
                    }
                }

                GroupBox(model.l10n.pm2Persistence) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Button(model.l10n.pm2Save) {
                                Task {
                                    await model.savePM2State()
                                }
                            }
                            Button(model.l10n.pm2Resurrect) {
                                isConfirmingResurrect = true
                            }
                            Button(model.l10n.showStartupHint) {
                                Task {
                                    startupHint = await model.fetchStartupCommand()
                                }
                            }
                        }

                        if !startupHint.isEmpty {
                            TextEditor(text: .constant(startupHint))
                                .font(.system(.body, design: .monospaced))
                                .frame(minHeight: 140)
                        }
                    }
                }

                HStack {
                    Spacer()
                    Button(model.l10n.saveSettings) {
                        Task {
                            await model.saveSettings()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding(20)
            .frame(maxWidth: 760, alignment: .leading)
        }
        .alert(model.l10n.resurrectAlertTitle, isPresented: $isConfirmingResurrect) {
            Button(model.l10n.cancel, role: .cancel) {}
            Button(model.l10n.resurrect, role: .destructive) {
                Task {
                    await model.resurrectPM2State()
                }
            }
        } message: {
            Text(model.l10n.resurrectAlertMessage)
        }
    }

    private func diagnosticRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(label)
                .foregroundStyle(.secondary)
                .frame(width: 120, alignment: .leading)
            Text(value)
                .textSelection(.enabled)
            Spacer()
        }
    }
}

private extension Binding where Value == String {
    init(_ source: Binding<String?>, replacingNilWith fallback: String) {
        self.init(
            get: { source.wrappedValue ?? fallback },
            set: { newValue in
                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                source.wrappedValue = trimmed.isEmpty ? nil : trimmed
            }
        )
    }
}
