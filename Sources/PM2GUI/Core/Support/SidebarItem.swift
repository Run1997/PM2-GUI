import Foundation

enum SidebarItem: String, CaseIterable, Identifiable {
    case processes
    case logs
    case settings

    var id: String { rawValue }

    func title(language: AppLanguage) -> String {
        let l10n = L10n(language: language)
        switch self {
        case .processes:
            return l10n.processes
        case .logs:
            return l10n.logs
        case .settings:
            return l10n.settings
        }
    }

    var systemImage: String {
        switch self {
        case .processes:
            return "list.bullet.rectangle"
        case .logs:
            return "text.alignleft"
        case .settings:
            return "gearshape"
        }
    }
}
