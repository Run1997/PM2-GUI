import Foundation

enum AppLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case english
    case chineseSimplified

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .english:
            return "English"
        case .chineseSimplified:
            return "中文"
        }
    }
}

struct L10n: Sendable {
    let language: AppLanguage

    var appTitle: String {
        switch language {
        case .english: return "PM2 GUI"
        case .chineseSimplified: return "PM2 图形界面"
        }
    }

    var refresh: String { text(en: "Refresh", zh: "刷新") }
    var startScript: String { text(en: "Start Script", zh: "启动脚本") }
    var importEcosystem: String { text(en: "Import Ecosystem", zh: "导入 Ecosystem") }
    var openMainWindow: String { text(en: "Open Main Window", zh: "打开主窗口") }
    var openLogsInMainWindow: String { text(en: "Open Logs In Main Window", zh: "在主窗口打开日志") }
    var menuBarUnavailable: String { text(en: "PM2 is unavailable", zh: "PM2 不可用") }
    var pm2ReachableSummary: String { text(en: "PM2 is reachable", zh: "PM2 可用") }
    var lastUpdated: String { text(en: "Last updated", zh: "上次刷新") }
    func processCountSummary(total: Int) -> String { text(en: "\(total) processes", zh: "\(total) 个进程") }
    var noPM2Processes: String { text(en: "No PM2 Processes", zh: "没有 PM2 进程") }
    var noPM2ProcessesDescription: String { text(en: "Start a script or import an ecosystem file to populate the process list.", zh: "启动一个脚本或导入 ecosystem 文件后，这里会显示进程列表。") }
    var startNewApp: String { text(en: "Start New App", zh: "启动新应用") }
    var name: String { text(en: "Name", zh: "名称") }
    var scriptPath: String { text(en: "Script or executable path", zh: "脚本或可执行文件路径") }
    var scriptPathPrompt: String { text(en: "Path", zh: "路径") }
    var workingDirectory: String { text(en: "Working directory", zh: "工作目录") }
    var browse: String { text(en: "Browse", zh: "浏览") }
    var arguments: String { text(en: "Arguments", zh: "参数") }
    var argumentsPrompt: String { text(en: "e.g. mcp or --port 3000", zh: "例如：mcp 或 --port 3000") }
    var interpreter: String { text(en: "Interpreter", zh: "解释器") }
    var interpreterPrompt: String { text(en: "e.g. none", zh: "例如：none") }
    func instances(_ value: Int) -> String { format(en: "Instances: \(value)", zh: "实例数：\(value)") }
    var watchForFileChanges: String { text(en: "Watch for file changes", zh: "监听文件变化") }
    var startSheetHint: String { text(en: "Example: to run `pm2 start gitnexus --name gitnexus-mcp --interpreter none -- mcp`, set the path to the gitnexus executable, Name to `gitnexus-mcp`, Interpreter to `none`, and Arguments to `mcp`.", zh: "示例：如果要执行 `pm2 start gitnexus --name gitnexus-mcp --interpreter none -- mcp`，这里的路径填 gitnexus 可执行文件绝对路径，名称填 `gitnexus-mcp`，解释器填 none，参数填 `mcp`。") }
    var cancel: String { text(en: "Cancel", zh: "取消") }
    var start: String { text(en: "Start", zh: "启动") }
    var selectScriptPathFirst: String { text(en: "Select a script or executable path before starting the app.", zh: "启动前请先选择脚本或可执行文件路径。") }
    var unknownScriptPath: String { text(en: "Unknown script or executable path", zh: "未知脚本或可执行文件路径") }
    var cpu: String { text(en: "CPU", zh: "CPU") }
    var memory: String { text(en: "Memory", zh: "内存") }
    var restarts: String { text(en: "Restarts", zh: "重启次数") }
    var instancesLabel: String { text(en: "Instances", zh: "实例数") }
    var selectProcess: String { text(en: "Select a Process", zh: "选择一个进程") }
    var selectProcessDescription: String { text(en: "Choose a PM2 process to inspect details and run actions.", zh: "选择一个 PM2 进程以查看详情并执行操作。") }
    var unknownExecutablePath: String { text(en: "Unknown executable path", zh: "未知可执行路径") }
    var actions: String { text(en: "Actions", zh: "操作") }
    var runtime: String { text(en: "Runtime", zh: "运行信息") }
    var status: String { text(en: "Status", zh: "状态") }
    var uptime: String { text(en: "Uptime", zh: "运行时长") }
    var execMode: String { text(en: "Exec Mode", zh: "执行模式") }
    var watch: String { text(en: "Watch", zh: "监听") }
    var paths: String { text(en: "Paths", zh: "路径") }
    var script: String { text(en: "Script", zh: "脚本") }
    var enabled: String { text(en: "Enabled", zh: "已启用") }
    var disabled: String { text(en: "Disabled", zh: "已禁用") }
    var unknown: String { text(en: "Unknown", zh: "未知") }
    var flushLogsTitle: String { text(en: "Flush all PM2 logs?", zh: "清空所有 PM2 日志？") }
    var flushLogs: String { text(en: "Flush Logs", zh: "清空日志") }
    var flushLogsDescription: String { text(en: "This clears PM2 log files for every managed process.", zh: "这会清空 PM2 管理的所有进程日志文件。") }
    var process: String { text(en: "Process", zh: "进程") }
    var stream: String { text(en: "Stream", zh: "流") }
    var filterLogs: String { text(en: "Filter logs", zh: "过滤日志") }
    var autoRefresh: String { text(en: "Auto Refresh", zh: "自动刷新") }
    var binaryPaths: String { text(en: "Binary Paths", zh: "二进制路径") }
    var pm2BinaryPath: String { text(en: "PM2 binary path", zh: "PM2 路径") }
    var nodeBinaryPath: String { text(en: "Node binary path", zh: "Node 路径") }
    var pm2HomePath: String { text(en: "PM2 home path", zh: "PM2 Home 路径") }
    var languageLabel: String { text(en: "Language", zh: "语言") }
    var behavior: String { text(en: "Behavior", zh: "行为设置") }
    var refreshInterval: String { text(en: "Refresh interval", zh: "刷新间隔") }
    func refreshIntervalValue(_ seconds: Double) -> String {
        switch language {
        case .english: return "\(Int(seconds)) sec"
        case .chineseSimplified: return "\(Int(seconds)) 秒"
        }
    }
    func logLineCount(_ count: Int) -> String {
        switch language {
        case .english: return "Log line count: \(count)"
        case .chineseSimplified: return "日志行数：\(count)"
        }
    }
    var autoRefreshLogs: String { text(en: "Auto refresh logs", zh: "自动刷新日志") }
    var diagnostics: String { text(en: "Diagnostics", zh: "诊断") }
    var pm2Reachable: String { text(en: "PM2 Reachable", zh: "PM2 可访问") }
    var yes: String { text(en: "Yes", zh: "是") }
    var no: String { text(en: "No", zh: "否") }
    var pm2Path: String { text(en: "PM2 Path", zh: "PM2 路径") }
    var pm2Version: String { text(en: "PM2 Version", zh: "PM2 版本") }
    var nodePath: String { text(en: "Node Path", zh: "Node 路径") }
    var nodeVersion: String { text(en: "Node Version", zh: "Node 版本") }
    var pm2Home: String { text(en: "PM2 Home", zh: "PM2 Home") }
    var notFound: String { text(en: "Not found", zh: "未找到") }
    var `default`: String { text(en: "Default", zh: "默认") }
    var pm2Persistence: String { text(en: "PM2 Persistence", zh: "PM2 持久化") }
    var pm2Save: String { text(en: "PM2 Save", zh: "保存 PM2 状态") }
    var pm2Resurrect: String { text(en: "PM2 Resurrect", zh: "恢复 PM2 状态") }
    var showStartupHint: String { text(en: "Show Startup Hint", zh: "显示 Startup 提示") }
    var saveSettings: String { text(en: "Save Settings", zh: "保存设置") }
    var resurrectAlertTitle: String { text(en: "Resurrect saved PM2 processes?", zh: "恢复已保存的 PM2 进程？") }
    var resurrect: String { text(en: "Resurrect", zh: "恢复") }
    var resurrectAlertMessage: String { text(en: "PM2 will restore the last saved process list and may start applications immediately.", zh: "PM2 将恢复上一次保存的进程列表，并可能立即启动应用。") }
    var pm2Diagnostics: String { text(en: "PM2 Diagnostics", zh: "PM2 诊断") }
    var diagnosticsFailed: String { text(en: "Diagnostics Failed", zh: "诊断失败") }
    var processRefreshFailed: String { text(en: "Process Refresh Failed", zh: "刷新进程失败") }
    func actionComplete(_ action: String) -> String { suffixTitle(action, en: "Complete", zh: "已完成") }
    func actionFailed(_ action: String) -> String { suffixTitle(action, en: "Failed", zh: "失败") }
    func processUpdatedSuccessfully(_ process: String) -> String { text(en: "\(process) was updated successfully.", zh: "\(process) 操作成功。") }
    var logRefreshFailed: String { text(en: "Log Refresh Failed", zh: "刷新日志失败") }
    var logsFlushed: String { text(en: "Logs Flushed", zh: "日志已清空") }
    var logsFlushedMessage: String { text(en: "PM2 log files were cleared.", zh: "PM2 日志文件已清空。") }
    var flushFailed: String { text(en: "Flush Failed", zh: "清空失败") }
    var startComplete: String { text(en: "Start Complete", zh: "启动完成") }
    func started(_ name: String) -> String { text(en: "Started \(name).", zh: "已启动 \(name)。") }
    var startFailed: String { text(en: "Start Failed", zh: "启动失败") }
    var importComplete: String { text(en: "Import Complete", zh: "导入完成") }
    var importedEcosystem: String { text(en: "Imported ecosystem file.", zh: "已导入 ecosystem 文件。") }
    var importFailed: String { text(en: "Import Failed", zh: "导入失败") }
    var pm2SaveComplete: String { text(en: "PM2 Save Complete", zh: "PM2 保存完成") }
    var pm2SaveMessage: String { text(en: "The current PM2 process list was persisted.", zh: "当前 PM2 进程列表已保存。") }
    var pm2SaveFailed: String { text(en: "PM2 Save Failed", zh: "PM2 保存失败") }
    var pm2ResurrectComplete: String { text(en: "PM2 Resurrect Complete", zh: "PM2 恢复完成") }
    var pm2ResurrectMessage: String { text(en: "Saved PM2 processes were restored.", zh: "已恢复保存的 PM2 进程。") }
    var pm2ResurrectFailed: String { text(en: "PM2 Resurrect Failed", zh: "PM2 恢复失败") }
    var startupHintFailed: String { text(en: "Startup Hint Failed", zh: "获取 Startup 提示失败") }
    var settingsSaved: String { text(en: "Settings Saved", zh: "设置已保存") }
    var settingsSavedMessage: String { text(en: "Refresh behavior and PM2 paths were updated.", zh: "刷新行为和 PM2 路径已更新。") }
    func pm2AutoConfiguredMessage(path: String) -> String { text(en: "PM2 was found automatically and saved as \(path).", zh: "已自动找到 PM2，并保存路径：\(path)。") }
    var pm2NotCheckedYet: String { text(en: "PM2 has not been checked yet.", zh: "尚未检查 PM2。") }
    var pm2DiagnosticsUnavailable: String { text(en: "PM2 diagnostics are unavailable.", zh: "PM2 诊断信息不可用。") }
    var binaryNotFoundPrefix: String { text(en: "Binary not found at", zh: "未找到可执行文件：") }
    var commandFailedPrefix: String { text(en: "Command failed:", zh: "命令执行失败：") }
    var failedToLaunchPrefix: String { text(en: "Failed to launch command:", zh: "启动命令失败：") }
    var decodeJListFailed: String { text(en: "Unable to decode `pm2 jlist` output.", zh: "无法解析 `pm2 jlist` 输出。") }
    var pm2NotFoundMessage: String { text(en: "PM2 was not found. Set the PM2 binary path in Settings or ensure it is available in your login shell PATH.", zh: "未找到 PM2。请在设置中填写 PM2 路径，或确保它已存在于登录 shell 的 PATH 中。") }
    var nodeNotFoundMessage: String { text(en: "Node was not found in the current environment. PM2 may still fail if it depends on a shell-managed Node installation.", zh: "当前环境未找到 Node。如果 PM2 依赖 shell 中管理的 Node，后续仍可能失败。") }
    func pm2AvailableMessage(path: String, version: String) -> String { text(en: "PM2 is available at \(path) (version \(version)).", zh: "PM2 可用：\(path)（版本 \(version)）。") }
    func pm2VersionUnknownMessage(path: String) -> String { text(en: "PM2 was found at \(path), but its version could not be determined.", zh: "已找到 PM2：\(path)，但无法确定其版本。") }
    func invalidConfiguredPath(name: String, path: String) -> String { text(en: "Configured \(name) path is not executable: \(path)", zh: "配置的 \(name) 路径不可执行：\(path)") }
    var scriptPathRequired: String { text(en: "A script or executable path is required.", zh: "必须提供脚本或可执行文件路径。") }
    var processes: String { text(en: "Processes", zh: "进程") }
    var logs: String { text(en: "Logs", zh: "日志") }
    var settings: String { text(en: "Settings", zh: "设置") }
    var online: String { text(en: "Online", zh: "在线") }
    var stopped: String { text(en: "Stopped", zh: "已停止") }
    var errored: String { text(en: "Errored", zh: "错误") }
    var launching: String { text(en: "Launching", zh: "启动中") }
    var oneLaunch: String { text(en: "One Launch", zh: "单次启动") }
    var stdout: String { text(en: "stdout", zh: "标准输出") }
    var stderr: String { text(en: "stderr", zh: "错误输出") }

    func actionTitle(_ action: PM2ProcessAction) -> String {
        switch action {
        case .start: return start
        case .stop: return text(en: "Stop", zh: "停止")
        case .restart: return text(en: "Restart", zh: "重启")
        case .reload: return text(en: "Reload", zh: "重载")
        case .delete: return text(en: "Delete", zh: "删除")
        }
    }

    func confirmationTitle(_ action: PM2ProcessAction, process: String) -> String {
        switch action {
        case .stop: return text(en: "Stop \(process)?", zh: "停止 \(process)？")
        case .reload: return text(en: "Reload \(process)?", zh: "重载 \(process)？")
        case .delete: return text(en: "Delete \(process)?", zh: "删除 \(process)？")
        case .restart: return text(en: "Restart \(process)?", zh: "重启 \(process)？")
        case .start: return text(en: "Start \(process)?", zh: "启动 \(process)？")
        }
    }

    func confirmationMessage(_ action: PM2ProcessAction, process: String) -> String {
        switch action {
        case .stop: return text(en: "\(process) will be stopped until you start or restart it again.", zh: "\(process) 将被停止，直到你再次启动或重启它。")
        case .reload: return text(en: "PM2 will reload \(process) and replace the running process.", zh: "PM2 将重载 \(process)，并替换当前运行进程。")
        case .delete: return text(en: "\(process) will be removed from PM2. You will need to start it again manually if you want it back.", zh: "\(process) 将从 PM2 中删除。如需恢复，需要你手动重新启动。")
        case .restart: return text(en: "PM2 will restart \(process).", zh: "PM2 将重启 \(process)。")
        case .start: return text(en: "PM2 will start \(process).", zh: "PM2 将启动 \(process)。")
        }
    }

    private func text(en: String, zh: String) -> String {
        switch language {
        case .english: return en
        case .chineseSimplified: return zh
        }
    }

    private func format(en: String, zh: String) -> String {
        text(en: en, zh: zh)
    }

    private func suffixTitle(_ title: String, en: String, zh: String) -> String {
        switch language {
        case .english: return "\(title) \(en)"
        case .chineseSimplified: return "\(title)\(zh)"
        }
    }
}
