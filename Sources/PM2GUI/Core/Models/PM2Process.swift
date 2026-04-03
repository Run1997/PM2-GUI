import Foundation

enum PM2ProcessStatus: Hashable, Sendable {
    case online
    case stopped
    case errored
    case launching
    case oneLaunchStatus
    case unknown(String)

    init(rawValue: String?) {
        switch rawValue?.lowercased() {
        case "online":
            self = .online
        case "stopped", "stop":
            self = .stopped
        case "errored", "error":
            self = .errored
        case "launching":
            self = .launching
        case "one-launch-status", "one_launch_status":
            self = .oneLaunchStatus
        case .some(let value):
            self = .unknown(value)
        case .none:
            self = .unknown("unknown")
        }
    }

    func title(language: AppLanguage) -> String {
        let l10n = L10n(language: language)
        switch self {
        case .online:
            return l10n.online
        case .stopped:
            return l10n.stopped
        case .errored:
            return l10n.errored
        case .launching:
            return l10n.launching
        case .oneLaunchStatus:
            return l10n.oneLaunch
        case .unknown(let value):
            return value
        }
    }
}

struct PM2Process: Decodable, Identifiable, Hashable, Sendable {
    struct Monit: Decodable, Hashable, Sendable {
        let cpu: Double
        let memory: UInt64

        private enum CodingKeys: String, CodingKey {
            case cpu
            case memory
        }

        init(cpu: Double = 0, memory: UInt64 = 0) {
            self.cpu = cpu
            self.memory = memory
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            cpu = try container.decodeFlexibleDouble(forKey: .cpu) ?? 0
            memory = try container.decodeFlexibleUInt64(forKey: .memory) ?? 0
        }
    }

    struct Environment: Decodable, Hashable, Sendable {
        let status: String?
        let restartTime: Int
        let uptimeTimestamp: Double?
        let execPath: String?
        let cwd: String?
        let instances: Int?
        let execMode: String?
        let watch: Bool

        private enum CodingKeys: String, CodingKey {
            case status
            case restartTime = "restart_time"
            case uptimeTimestamp = "pm_uptime"
            case execPath = "pm_exec_path"
            case cwd = "pm_cwd"
            case instances
            case execMode = "exec_mode"
            case watch
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            status = try container.decodeFlexibleString(forKey: .status)
            restartTime = try container.decodeFlexibleInt(forKey: .restartTime) ?? 0
            uptimeTimestamp = try container.decodeFlexibleDouble(forKey: .uptimeTimestamp)
            execPath = try container.decodeFlexibleString(forKey: .execPath)
            cwd = try container.decodeFlexibleString(forKey: .cwd)
            instances = try container.decodeFlexibleInt(forKey: .instances)
            execMode = try container.decodeFlexibleString(forKey: .execMode)
            watch = try container.decodeFlexibleBool(forKey: .watch) ?? false
        }
    }

    let pmID: Int?
    let name: String
    let monit: Monit
    let environment: Environment

    private enum CodingKeys: String, CodingKey {
        case pmID = "pm_id"
        case name
        case monit
        case environment = "pm2_env"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        pmID = try container.decodeFlexibleInt(forKey: .pmID)
        name = try container.decode(String.self, forKey: .name)
        monit = try container.decodeIfPresent(Monit.self, forKey: .monit) ?? Monit()
        environment = try container.decode(Environment.self, forKey: .environment)
    }

    var id: String {
        if let pmID {
            return "id:\(pmID)"
        }
        return "name:\(name)"
    }

    var status: PM2ProcessStatus {
        PM2ProcessStatus(rawValue: environment.status)
    }

    var cpu: Double {
        monit.cpu
    }

    var memoryBytes: UInt64 {
        monit.memory
    }

    var restartCount: Int {
        environment.restartTime
    }

    var uptime: Date? {
        guard let uptimeTimestamp = environment.uptimeTimestamp else {
            return nil
        }
        return Date(timeIntervalSince1970: uptimeTimestamp / 1000)
    }

    var commandTarget: String {
        if let pmID {
            return String(pmID)
        }
        return name
    }
}

enum PM2ProcessAction: String, CaseIterable, Sendable {
    case start
    case stop
    case restart
    case reload
    case delete

    var requiresConfirmation: Bool {
        switch self {
        case .stop, .reload, .delete:
            return true
        case .start, .restart:
            return false
        }
    }

    var isDestructive: Bool {
        switch self {
        case .delete:
            return true
        default:
            return false
        }
    }
}
