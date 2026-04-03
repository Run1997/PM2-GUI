import Foundation

struct AppSettings: Codable, Sendable {
    var language: AppLanguage
    var pm2BinaryPath: String?
    var nodeBinaryPath: String?
    var pm2HomePath: String?
    var refreshIntervalSeconds: Double
    var logTailLineCount: Int
    var autoRefreshLogs: Bool

    static let `default` = AppSettings(
        language: .english,
        pm2BinaryPath: nil,
        nodeBinaryPath: nil,
        pm2HomePath: nil,
        refreshIntervalSeconds: 3,
        logTailLineCount: 200,
        autoRefreshLogs: true
    )

    private enum CodingKeys: String, CodingKey {
        case language
        case pm2BinaryPath
        case nodeBinaryPath
        case pm2HomePath
        case refreshIntervalSeconds
        case logTailLineCount
        case autoRefreshLogs
    }

    init(
        language: AppLanguage,
        pm2BinaryPath: String?,
        nodeBinaryPath: String?,
        pm2HomePath: String?,
        refreshIntervalSeconds: Double,
        logTailLineCount: Int,
        autoRefreshLogs: Bool
    ) {
        self.language = language
        self.pm2BinaryPath = pm2BinaryPath
        self.nodeBinaryPath = nodeBinaryPath
        self.pm2HomePath = pm2HomePath
        self.refreshIntervalSeconds = refreshIntervalSeconds
        self.logTailLineCount = logTailLineCount
        self.autoRefreshLogs = autoRefreshLogs
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        language = try container.decodeIfPresent(AppLanguage.self, forKey: .language) ?? .english
        pm2BinaryPath = try container.decodeIfPresent(String.self, forKey: .pm2BinaryPath)
        nodeBinaryPath = try container.decodeIfPresent(String.self, forKey: .nodeBinaryPath)
        pm2HomePath = try container.decodeIfPresent(String.self, forKey: .pm2HomePath)
        refreshIntervalSeconds = try container.decodeIfPresent(Double.self, forKey: .refreshIntervalSeconds) ?? 3
        logTailLineCount = try container.decodeIfPresent(Int.self, forKey: .logTailLineCount) ?? 200
        autoRefreshLogs = try container.decodeIfPresent(Bool.self, forKey: .autoRefreshLogs) ?? true
    }
}

enum AppSettingsStore {
    private static let key = "pm2-gui.settings"

    static func load(defaults: UserDefaults = .standard) -> AppSettings {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            return .default
        }
        return decoded
    }

    static func save(_ settings: AppSettings, defaults: UserDefaults = .standard) {
        guard let data = try? JSONEncoder().encode(settings) else {
            return
        }
        defaults.set(data, forKey: key)
    }
}
