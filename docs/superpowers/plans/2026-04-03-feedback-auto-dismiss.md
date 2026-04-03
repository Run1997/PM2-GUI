# Feedback Auto Dismiss Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make transient success banners dismiss automatically while keeping warning and error banners persistent.

**Architecture:** Add dismissal policy to `FeedbackMessage.Kind`, manage one cancellation-aware dismissal task in `AppModel`, and cover the behavior with focused app-model tests using short delays.

**Tech Stack:** Swift, SwiftUI, XCTest, Observation

---

### Task 1: Add Failing Feedback Lifecycle Tests

**Files:**
- Create: `Tests/PM2GUITests/FeedbackLifecycleTests.swift`
- Modify: `Tests/PM2GUITests/PM2AutoDiscoveryTests.swift`

- [ ] **Step 1: Write the failing tests**

```swift
@MainActor
func testSuccessFeedbackAutoDismisses() async {
    let model = AppModel(
        settings: .default,
        repository: PM2Repository(runner: StubShellCommandRunner(shellResults: [:])),
        saveSettings: { _ in },
        feedbackDismissDelay: { kind in kind == .success ? .milliseconds(10) : nil }
    )

    await model.saveSettings()
    XCTAssertEqual(model.feedback?.kind, .success)

    try? await Task.sleep(for: .milliseconds(50))

    XCTAssertNil(model.feedback)
}

@MainActor
func testErrorFeedbackDoesNotAutoDismiss() async {
    let settings = AppSettings(
        language: .english,
        pm2BinaryPath: "/not/executable/pm2",
        nodeBinaryPath: nil,
        pm2HomePath: nil,
        refreshIntervalSeconds: 3,
        logTailLineCount: 200,
        autoRefreshLogs: true
    )
    let model = AppModel(
        settings: settings,
        repository: PM2Repository(runner: StubShellCommandRunner(shellResults: [:])),
        saveSettings: { _ in },
        feedbackDismissDelay: { kind in kind == .success ? .milliseconds(10) : nil }
    )

    await model.refreshDiagnostics()
    XCTAssertEqual(model.feedback?.kind, .error)

    try? await Task.sleep(for: .milliseconds(50))

    XCTAssertEqual(model.feedback?.kind, .error)
}
```

- [ ] **Step 2: Run the new tests to verify they fail**

Run: `swift test --filter FeedbackLifecycleTests`
Expected: FAIL because `AppModel` does not yet support auto-dismiss delay injection or success auto-dismiss behavior

### Task 2: Implement Feedback Policy

**Files:**
- Modify: `Sources/PM2GUI/Core/Support/FeedbackMessage.swift`
- Modify: `Sources/PM2GUI/App/AppModel.swift`

- [ ] **Step 1: Add dismissal policy to feedback kind**

```swift
var autoDismissDelay: Duration? {
    switch self {
    case .success:
        return .seconds(3)
    case .warning, .error:
        return nil
    }
}
```

- [ ] **Step 2: Add dismissal task management in the app model**

```swift
private var feedbackDismissTask: Task<Void, Never>?
private let feedbackDismissDelay: @Sendable (FeedbackMessage.Kind) -> Duration?
```

When `setFeedback` runs:

```swift
feedbackDismissTask?.cancel()
feedback = message

guard let delay = feedbackDismissDelay(message.kind) else {
    feedbackDismissTask = nil
    return
}

feedbackDismissTask = Task {
    try? await Task.sleep(for: delay)
    guard !Task.isCancelled else { return }
    if feedback == message {
        feedback = nil
    }
    feedbackDismissTask = nil
}
```

When `clearFeedback` runs, cancel the task before clearing the message.

- [ ] **Step 3: Run the lifecycle tests**

Run: `swift test --filter FeedbackLifecycleTests`
Expected: PASS

### Task 3: Regression Verification

**Files:**
- Verify only

- [ ] **Step 1: Run the full test suite**

Run: `swift test`
Expected: all tests pass

- [ ] **Step 2: Run a production build**

Run: `swift build -c release`
Expected: build completes successfully
