# PM2 Auto Discovery Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Automatically discover a usable PM2 binary path when the app launches without a configured PM2 path, persist that path, and immediately use it.

**Architecture:** Add a dedicated PM2 discovery path in the repository layer, call it from the app model before diagnostics, and keep the UI passive so the discovered path simply appears in Settings. Cover the discovery logic with focused tests and expose a localized success message when auto-configuration succeeds.

**Tech Stack:** Swift, SwiftUI, XCTest, Observation

---

### Task 1: Add Discovery Tests

**Files:**
- Modify: `Sources/PM2GUI/Core/Repository/PM2Repository.swift`
- Create: `Tests/PM2GUITests/PM2AutoDiscoveryTests.swift`

- [ ] **Step 1: Write the failing repository discovery tests**

```swift
import XCTest
@testable import PM2GUI

final class PM2AutoDiscoveryTests: XCTestCase {
    func testDiscoverPM2PathPrefersShellLookup() async throws {
        let repository = PM2Repository(
            runner: StubShellCommandRunner(shellResults: ["command -v pm2": .success("/custom/bin/pm2\n")]),
            isExecutableFile: { _ in false }
        )

        let resolved = await repository.discoverPM2BinaryPath(settings: .default)

        XCTAssertEqual(resolved, "/custom/bin/pm2")
    }

    func testDiscoverPM2PathFallsBackToCommonHomebrewLocation() async throws {
        let repository = PM2Repository(
            runner: StubShellCommandRunner(shellResults: ["command -v pm2": .failure]),
            isExecutableFile: { $0 == "/opt/homebrew/bin/pm2" }
        )

        let resolved = await repository.discoverPM2BinaryPath(settings: .default)

        XCTAssertEqual(resolved, "/opt/homebrew/bin/pm2")
    }

    func testDiscoverPM2PathReturnsNilWhenNothingIsFound() async throws {
        let repository = PM2Repository(
            runner: StubShellCommandRunner(shellResults: ["command -v pm2": .failure]),
            isExecutableFile: { _ in false }
        )

        let resolved = await repository.discoverPM2BinaryPath(settings: .default)

        XCTAssertNil(resolved)
    }
}
```

- [ ] **Step 2: Run the new tests to verify they fail**

Run: `swift test --filter PM2AutoDiscoveryTests`
Expected: FAIL because `discoverPM2BinaryPath` and test helpers do not exist yet

### Task 2: Implement Repository Discovery

**Files:**
- Modify: `Sources/PM2GUI/Core/Repository/PM2Repository.swift`

- [ ] **Step 1: Add injectable dependencies and the discovery method**

```swift
struct PM2Repository {
    private let runner: ShellCommandRunning
    private let isExecutableFile: @Sendable (String) -> Bool

    init(
        runner: ShellCommandRunning = ShellCommandRunner(),
        isExecutableFile: @escaping @Sendable (String) -> Bool = { FileManager.default.isExecutableFile(atPath: $0) }
    ) {
        self.runner = runner
        self.isExecutableFile = isExecutableFile
    }

    func discoverPM2BinaryPath(settings: AppSettings) async -> String? {
        if let resolved = try? await runner.runShell("command -v pm2", settings: settings)
            .stdout
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !resolved.isEmpty {
            return resolved
        }

        for path in ["/opt/homebrew/bin/pm2", "/usr/local/bin/pm2"] where isExecutableFile(path) {
            return path
        }

        return nil
    }
}
```

- [ ] **Step 2: Keep existing validation behavior using the injectable executable checker**

Run: `swift test --filter StartRequestCommandTests`
Expected: PASS

### Task 3: Implement AppModel Auto-Configuration

**Files:**
- Modify: `Sources/PM2GUI/App/AppModel.swift`
- Modify: `Sources/PM2GUI/Core/Support/Localization.swift`

- [ ] **Step 1: Add the auto-configuration helper and call it during startup**

```swift
func start() async {
    await autoConfigurePM2IfNeeded()
    await refreshAll()
    startProcessPolling()
}

func autoConfigurePM2IfNeeded() async {
    guard settings.pm2BinaryPath.trimmedNonEmpty == nil else {
        return
    }

    guard let discoveredPath = await repository.discoverPM2BinaryPath(settings: settings) else {
        return
    }

    settings.pm2BinaryPath = discoveredPath
    AppSettingsStore.save(settings)
    setFeedback(.success, title: l10n.settingsSaved, message: l10n.pm2AutoConfiguredMessage(path: discoveredPath))
}
```

- [ ] **Step 2: Add localized copy for the success banner**

```swift
func pm2AutoConfiguredMessage(path: String) -> String {
    text(
        en: "PM2 was found automatically and saved as \(path).",
        zh: "已自动找到 PM2，并保存路径：\(path)。"
    )
}
```

- [ ] **Step 3: Run the discovery tests and localization tests**

Run: `swift test --filter PM2AutoDiscoveryTests`
Expected: PASS

Run: `swift test --filter LocalizationTests`
Expected: PASS

### Task 4: Full Verification

**Files:**
- Verify only

- [ ] **Step 1: Run the full test suite**

Run: `swift test`
Expected: all tests pass

- [ ] **Step 2: Run a production build**

Run: `swift build -c release`
Expected: build completes successfully
