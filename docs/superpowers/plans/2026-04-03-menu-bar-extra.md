# Menu Bar Extra Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a lightweight macOS menu bar control surface for PM2 GUI that shows PM2 status, exposes global actions, and supports quick per-process actions without requiring the main window first.

**Architecture:** Keep the existing `AppModel` as the main window state owner and introduce a dedicated `MenuBarModel` that reuses `PM2Repository` and shared settings. Add a `MenuBarExtra` scene with a compact SwiftUI view, and route "open main window / settings / logs" back through the existing app state instead of duplicating full-window logic.

**Tech Stack:** SwiftUI, Observation, AppKit, Swift Concurrency, XCTest

---

### Task 1: Add Main-Window Routing Hooks For Menu Bar Actions

**Files:**
- Modify: `Sources/PM2GUI/App/AppModel.swift`
- Modify: `Sources/PM2GUI/App/PM2GUIApp.swift`
- Test: `Tests/PM2GUITests/MenuBarRoutingTests.swift`

- [ ] **Step 1: Write the failing routing tests**

Create `Tests/PM2GUITests/MenuBarRoutingTests.swift` with focused tests for switching the existing main UI from menu-bar actions:

```swift
import XCTest
@testable import PM2GUI

@MainActor
final class MenuBarRoutingTests: XCTestCase {
    func testOpenSettingsSelectsSettingsSidebar() {
        let model = AppModel(repository: PM2Repository(runner: StubShellCommandRunner(shellResults: [:])))

        model.openSettingsFromMenuBar()

        XCTAssertEqual(model.selectedSidebar, .settings)
    }

    func testOpenLogsSelectsLogsSidebarAndProcess() {
        let model = AppModel(repository: PM2Repository(runner: StubShellCommandRunner(shellResults: [:])))
        model.processes = [
            fixtureProcess(id: 7, name: "api", status: "online")
        ]

        model.openLogsFromMenuBar(for: "id:7")

        XCTAssertEqual(model.selectedSidebar, .logs)
        XCTAssertEqual(model.selectedLogProcessID, "id:7")
        XCTAssertEqual(model.selectedProcessID, "id:7")
    }

    private func fixtureProcess(id: Int, name: String, status: String) -> PM2Process {
        let json = """
        {
          "pm_id": \(id),
          "name": "\(name)",
          "monit": { "cpu": 0, "memory": 0 },
          "pm2_env": {
            "status": "\(status)",
            "restart_time": 0,
            "pm_uptime": 1710000000000
          }
        }
        """.data(using: .utf8)!

        return try! JSONDecoder().decode(PM2Process.self, from: json)
    }
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `swift test --filter MenuBarRoutingTests`
Expected: FAIL because `openSettingsFromMenuBar` and `openLogsFromMenuBar` do not exist yet

- [ ] **Step 3: Add minimal routing APIs to `AppModel`**

Add menu-bar-facing helpers in `Sources/PM2GUI/App/AppModel.swift`:

```swift
func openProcessesFromMenuBar() {
    selectedSidebar = .processes
}

func openSettingsFromMenuBar() {
    selectedSidebar = .settings
}

func openLogsFromMenuBar(for processID: String?) {
    if let processID {
        selectedProcessID = processID
        selectedLogProcessID = processID
    }
    selectedSidebar = .logs
}
```

Also add an activation hook so menu-bar actions can bring the app forward:

```swift
private let activateApplication: @Sendable () -> Void

init(
    settings: AppSettings = AppSettingsStore.load(),
    repository: PM2Repository = PM2Repository(),
    saveSettings: @escaping @Sendable (AppSettings) -> Void = { AppSettingsStore.save($0) },
    feedbackDismissDelay: @escaping @Sendable (FeedbackMessage.Kind) -> Duration? = { $0.autoDismissDelay },
    activateApplication: @escaping @Sendable () -> Void = {
        DispatchQueue.main.async {
            NSApp.setActivationPolicy(.regular)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
) {
    self.activateApplication = activateApplication
    self.settings = settings
    self.repository = repository
    self.saveSettingsStore = saveSettings
    self.feedbackDismissDelay = feedbackDismissDelay
}
```

- [ ] **Step 4: Add one explicit "show main window" helper**

In `AppModel.swift`, add:

```swift
func openMainWindowFromMenuBar() {
    selectedSidebar = .processes
    activateApplication()
}
```

Then make the settings/log routing helpers call `activateApplication()` after updating selection.

- [ ] **Step 5: Run the routing tests to verify they pass**

Run: `swift test --filter MenuBarRoutingTests`
Expected: PASS

### Task 2: Add A Dedicated Menu Bar State Model

**Files:**
- Create: `Sources/PM2GUI/Features/MenuBar/MenuBarModel.swift`
- Modify: `Sources/PM2GUI/Core/Support/Localization.swift`
- Test: `Tests/PM2GUITests/MenuBarModelTests.swift`

- [ ] **Step 1: Write failing tests for menu-bar summary behavior**

Create `Tests/PM2GUITests/MenuBarModelTests.swift` with coverage for summary counts, unavailable-PM2 state, and menu-bar action feedback:

```swift
import XCTest
@testable import PM2GUI

@MainActor
final class MenuBarModelTests: XCTestCase {
    func testRefreshBuildsStatusCountsFromProcesses() async {
        let repository = PM2Repository(runner: StubShellCommandRunner(shellResults: [:]))
        let model = MenuBarModel(
            settingsProvider: { .default },
            repository: repository,
            fetchDiagnostics: {
                EnvironmentDiagnostics(
                    nodePath: "/opt/homebrew/bin/node",
                    pm2Path: "/opt/homebrew/bin/pm2",
                    pm2Home: nil,
                    nodeVersion: "v22.0.0",
                    pm2Version: "6.0.0",
                    shellPath: "/bin/zsh",
                    isPM2Reachable: true,
                    diagnosticMessages: []
                )
            },
            fetchProcesses: {
                [
                    fixtureProcess(id: 1, name: "api", status: "online"),
                    fixtureProcess(id: 2, name: "worker", status: "stopped"),
                    fixtureProcess(id: 3, name: "cron", status: "errored")
                ]
            },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        await model.refresh()

        XCTAssertEqual(model.summary.totalCount, 3)
        XCTAssertEqual(model.summary.onlineCount, 1)
        XCTAssertEqual(model.summary.stoppedCount, 1)
        XCTAssertEqual(model.summary.erroredCount, 1)
    }

    func testRefreshUsesUnavailableMessageWhenPM2CannotBeReached() async {
        let model = MenuBarModel(
            settingsProvider: { .default },
            repository: PM2Repository(runner: StubShellCommandRunner(shellResults: [:])),
            fetchDiagnostics: {
                EnvironmentDiagnostics(
                    nodePath: nil,
                    pm2Path: nil,
                    pm2Home: nil,
                    nodeVersion: nil,
                    pm2Version: nil,
                    shellPath: "/bin/zsh",
                    isPM2Reachable: false,
                    diagnosticMessages: ["PM2 missing"]
                )
            },
            fetchProcesses: { XCTFail("Processes should not be fetched"); return [] },
            openMainWindow: {},
            openSettings: {},
            openLogs: { _ in }
        )

        await model.refresh()

        XCTAssertFalse(model.summary.isReachable)
        XCTAssertTrue(model.processes.isEmpty)
    }

    private func fixtureProcess(id: Int, name: String, status: String) -> PM2Process {
        let json = """
        {
          "pm_id": \(id),
          "name": "\(name)",
          "monit": { "cpu": 0, "memory": 0 },
          "pm2_env": {
            "status": "\(status)",
            "restart_time": 0,
            "pm_uptime": 1710000000000
          }
        }
        """.data(using: .utf8)!

        return try! JSONDecoder().decode(PM2Process.self, from: json)
    }
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `swift test --filter MenuBarModelTests`
Expected: FAIL because `MenuBarModel` does not exist yet

- [ ] **Step 3: Create the menu-bar model with compact summary state**

Create `Sources/PM2GUI/Features/MenuBar/MenuBarModel.swift` with a focused observable model:

```swift
import Foundation
import Observation

@MainActor
@Observable
final class MenuBarModel {
    struct Summary: Sendable, Equatable {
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

    private let settingsProvider: @Sendable () -> AppSettings
    private let repository: PM2Repository
    private let fetchDiagnostics: @Sendable () async throws -> EnvironmentDiagnostics
    private let fetchProcesses: @Sendable () async throws -> [PM2Process]
    private let openMainWindow: @Sendable () -> Void
    private let openSettings: @Sendable () -> Void
    private let openLogs: @Sendable (String?) -> Void

    init(
        settingsProvider: @escaping @Sendable () -> AppSettings,
        repository: PM2Repository,
        fetchDiagnostics: @escaping @Sendable () async throws -> EnvironmentDiagnostics,
        fetchProcesses: @escaping @Sendable () async throws -> [PM2Process],
        openMainWindow: @escaping @Sendable () -> Void,
        openSettings: @escaping @Sendable () -> Void,
        openLogs: @escaping @Sendable (String?) -> Void
    ) {
        self.settingsProvider = settingsProvider
        self.repository = repository
        self.fetchDiagnostics = fetchDiagnostics
        self.fetchProcesses = fetchProcesses
        self.openMainWindow = openMainWindow
        self.openSettings = openSettings
        self.openLogs = openLogs
    }
}
```

Compute counts from `PM2Process.status` and set:

```swift
summary = Summary(
    isReachable: diagnostics.isPM2Reachable,
    totalCount: fetched.count,
    onlineCount: fetched.filter { $0.status == .online }.count,
    stoppedCount: fetched.filter { $0.status == .stopped }.count,
    erroredCount: fetched.filter { $0.status == .errored }.count,
    primaryMessage: diagnostics.isPM2Reachable ? l10n.pm2ReachableSummary : diagnostics.primaryMessage,
    lastRefreshDate: .now
)
```

- [ ] **Step 4: Add menu-bar-specific localized strings**

Extend `Sources/PM2GUI/Core/Support/Localization.swift` with short labels used only by the menu bar:

```swift
var openMainWindow: String { text(en: "Open Main Window", zh: "打开主窗口") }
var openLogsInMainWindow: String { text(en: "Open Logs In Main Window", zh: "在主窗口打开日志") }
var menuBarUnavailable: String { text(en: "PM2 is unavailable", zh: "PM2 不可用") }
var pm2ReachableSummary: String { text(en: "PM2 is reachable", zh: "PM2 可用") }
var lastUpdated: String { text(en: "Last updated", zh: "上次刷新") }
func processCountSummary(total: Int) -> String { text(en: "\(total) processes", zh: "\(total) 个进程") }
```

- [ ] **Step 5: Run the menu-bar model tests to verify they pass**

Run: `swift test --filter MenuBarModelTests`
Expected: PASS

### Task 3: Build The Menu Bar SwiftUI Surface

**Files:**
- Create: `Sources/PM2GUI/Features/MenuBar/MenuBarExtraView.swift`
- Modify: `Sources/PM2GUI/Core/Support/Localization.swift`

- [ ] **Step 1: Add a compact menu-bar view skeleton**

Create `Sources/PM2GUI/Features/MenuBar/MenuBarExtraView.swift`:

```swift
import SwiftUI

struct MenuBarExtraView: View {
    @Bindable var model: MenuBarModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            summarySection
            Divider()
            globalActionsSection
            Divider()
            processListSection
            if let feedback = model.feedback {
                Divider()
                feedbackSection(feedback)
            }
        }
        .padding(14)
        .frame(width: 340)
        .task {
            await model.refreshIfNeeded()
        }
    }
}
```

- [ ] **Step 2: Render summary and global actions first**

Add summary and global action sections with existing commands:

```swift
private var globalActionsSection: some View {
    VStack(alignment: .leading, spacing: 8) {
        Button(model.l10n.refresh) {
            Task { await model.refresh() }
        }
        Button(model.l10n.pm2Save) {
            Task { await model.saveState() }
        }
        Button(model.l10n.pm2Resurrect) {
            Task { await model.resurrectState() }
        }
        Button(model.l10n.showStartupHint) {
            Task { await model.showStartupHintInFeedback() }
        }
        Button(model.l10n.openMainWindow) {
            model.openMainWindow()
        }
        Button(model.l10n.settings) {
            model.openSettings()
        }
    }
}
```

- [ ] **Step 3: Add process rows with lightweight per-process actions**

Use a short list and a small row view:

```swift
private var processListSection: some View {
    VStack(alignment: .leading, spacing: 8) {
        ForEach(model.processes.prefix(8)) { process in
            MenuBarProcessRow(
                process: process,
                language: model.settings.language,
                onStart: { Task { await model.perform(.start, on: process) } },
                onStop: { Task { await model.perform(.stop, on: process) } },
                onRestart: { Task { await model.perform(.restart, on: process) } },
                onReload: { Task { await model.perform(.reload, on: process) } },
                onOpenLogs: { model.openLogs(for: process.id) }
            )
        }
    }
}
```

The row’s secondary detail should prefer uptime, then restarts:

```swift
if let uptime = process.uptime {
    Text(Formatters.relativeString(since: uptime))
} else {
    Text("\(l10n.restarts): \(process.restartCount)")
}
```

- [ ] **Step 4: Add a simple feedback footer**

Render menu-bar feedback using the existing `FeedbackMessage.Kind` colors and titles:

```swift
@ViewBuilder
private func feedbackSection(_ feedback: FeedbackMessage) -> some View {
    HStack(alignment: .top, spacing: 8) {
        Image(systemName: feedback.kind.iconName)
            .foregroundStyle(feedback.kind.tint)
        VStack(alignment: .leading, spacing: 2) {
            Text(feedback.title).font(.subheadline.weight(.semibold))
            Text(feedback.message).font(.caption)
        }
    }
}
```

- [ ] **Step 5: Build to catch SwiftUI compile issues**

Run: `swift build`
Expected: BUILD SUCCEEDED

### Task 4: Attach `MenuBarExtra` To The App And Verify End-To-End

**Files:**
- Modify: `Sources/PM2GUI/App/PM2GUIApp.swift`
- Modify: `Sources/PM2GUI/App/AppModel.swift`
- Modify: `README.md`
- Test: `Tests/PM2GUITests/MenuBarModelTests.swift`

- [ ] **Step 1: Add the menu bar scene to the app**

Update `Sources/PM2GUI/App/PM2GUIApp.swift` to own both models and declare the scene:

```swift
@main
struct PM2GUIApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model: AppModel
    @State private var menuBarModel: MenuBarModel

    init() {
        let repository = PM2Repository()
        let appModel = AppModel(repository: repository)
        _model = State(initialValue: appModel)
        _menuBarModel = State(
            initialValue: MenuBarModel(
                settingsProvider: { appModel.settings },
                repository: repository,
                fetchDiagnostics: { try await repository.fetchEnvironmentDiagnostics(settings: appModel.settings) },
                fetchProcesses: { try await repository.fetchProcesses(settings: appModel.settings) },
                openMainWindow: { appModel.openMainWindowFromMenuBar() },
                openSettings: { appModel.openSettingsFromMenuBar() },
                openLogs: { processID in appModel.openLogsFromMenuBar(for: processID) }
            )
        )
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(model)
                .task { await model.start() }
        }

        MenuBarExtra {
            MenuBarExtraView(model: menuBarModel)
        } label: {
            Image(systemName: "server.rack")
        }
    }
}
```

- [ ] **Step 2: Keep menu-bar state aligned with app settings**

In `MenuBarModel`, read settings via `settingsProvider()` on every refresh and action instead of storing a stale copy:

```swift
private var settings: AppSettings {
    settingsProvider()
}
```

Use that computed value anywhere the repository is called.

- [ ] **Step 3: Document the new behavior**

Update `README.md` packaging/usage documentation with one short note:

```markdown
## Menu Bar Access

When PM2 GUI is running, it also exposes a lightweight menu bar control surface for status checks, quick PM2 actions, and per-process start/stop/restart/reload actions.
```

- [ ] **Step 4: Run the targeted tests**

Run: `swift test --filter MenuBar`
Expected: PASS for `MenuBarRoutingTests` and `MenuBarModelTests`

- [ ] **Step 5: Run a full build and package verification**

Run: `swift build`
Expected: BUILD SUCCEEDED

Run: `./scripts/package-macos-app.sh`
Expected: `dist/PM2GUI.app` and `dist/PM2GUI.dmg` are generated successfully with the menu bar feature included
