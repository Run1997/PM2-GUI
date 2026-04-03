import Foundation

enum PM2LogKind: String, CaseIterable, Identifiable, Sendable {
    case stdout
    case stderr

    var id: String { rawValue }

    var pm2Flag: String {
        switch self {
        case .stdout:
            return "--out"
        case .stderr:
            return "--err"
        }
    }

    func title(language: AppLanguage) -> String {
        let l10n = L10n(language: language)
        switch self {
        case .stdout:
            return l10n.stdout
        case .stderr:
            return l10n.stderr
        }
    }
}

struct EnvironmentDiagnostics: Sendable {
    let nodePath: String?
    let pm2Path: String?
    let pm2Home: String?
    let nodeVersion: String?
    let pm2Version: String?
    let shellPath: String?
    let isPM2Reachable: Bool
    let diagnosticMessages: [String]

    static let empty = EnvironmentDiagnostics(
        nodePath: nil,
        pm2Path: nil,
        pm2Home: nil,
        nodeVersion: nil,
        pm2Version: nil,
        shellPath: "/bin/zsh",
        isPM2Reachable: false,
        diagnosticMessages: [L10n(language: AppLanguage.english).pm2NotCheckedYet]
    )

    var primaryMessage: String {
        diagnosticMessages.first ?? L10n(language: AppLanguage.english).pm2DiagnosticsUnavailable
    }
}
