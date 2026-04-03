# Start Request Interpreter Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a general optional `Interpreter` field to the start-app GUI so PM2 commands like `--interpreter none` can be started from the app.

**Architecture:** Extend `StartRequest` with an optional interpreter string, surface it in the start sheet, and have `PM2Repository.buildStartArguments` append `--interpreter <value>` only when the field is non-empty. Keep the current default behavior unchanged when the field is blank.

**Tech Stack:** Swift 6, SwiftUI, XCTest, Swift Package Manager

---

### Task 1: Add repository-level regression coverage

**Files:**
- Modify: `Tests/PM2GUITests/StartRequestCommandTests.swift`

- [ ] **Step 1: Write the failing test**

```swift
func testBuildStartArgumentsIncludesInterpreterWhenProvided() throws {
    let repository = PM2Repository()
    let request = StartRequest(
        name: "gitnexus-mcp",
        scriptPath: "/opt/homebrew/bin/gitnexus",
        workingDirectory: "/Users/run/project",
        argumentsText: "mcp",
        interpreter: "none",
        instances: 1,
        watch: false
    )

    let arguments = try repository.buildStartArguments(from: request)

    XCTAssertEqual(arguments, [
        "start",
        "/opt/homebrew/bin/gitnexus",
        "--name", "gitnexus-mcp",
        "--interpreter", "none",
        "--cwd", "/Users/run/project",
        "--",
        "mcp"
    ])
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `swift test --filter StartRequestCommandTests/testBuildStartArgumentsIncludesInterpreterWhenProvided`
Expected: FAIL because `StartRequest` has no `interpreter` field yet.

- [ ] **Step 3: Write minimal implementation**

```swift
struct StartRequest: Equatable, Sendable {
    var interpreter: String

    var trimmedInterpreter: String? {
        interpreter.trimmedNonEmpty
    }
}

if let interpreter = request.trimmedInterpreter {
    arguments.append(contentsOf: ["--interpreter", interpreter])
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `swift test --filter StartRequestCommandTests/testBuildStartArgumentsIncludesInterpreterWhenProvided`
Expected: PASS

### Task 2: Add the GUI field and labels

**Files:**
- Modify: `Sources/PM2GUI/Features/Processes/ProcessesView.swift`
- Modify: `Sources/PM2GUI/Core/Models/StartRequest.swift`
- Modify: `Sources/PM2GUI/Core/Support/Localization.swift`

- [ ] **Step 1: Add a localized label**

```swift
var interpreter: String { text(en: "Interpreter", zh: "解释器") }
```

- [ ] **Step 2: Add the form field**

```swift
TextField(model.l10n.interpreter, text: $request.interpreter, prompt: Text("none"))
```

- [ ] **Step 3: Keep default behavior unchanged**

```swift
static let empty = StartRequest(
    name: "",
    scriptPath: "",
    workingDirectory: "",
    argumentsText: "",
    interpreter: "",
    instances: 1,
    watch: false
)
```

- [ ] **Step 4: Run the targeted tests**

Run: `swift test --filter StartRequestCommandTests`
Expected: PASS

### Task 3: Verify the full change set

**Files:**
- Modify: `Tests/PM2GUITests/StartRequestCommandTests.swift`

- [ ] **Step 1: Add a blank-interpreter regression**

```swift
func testBuildStartArgumentsOmitsInterpreterWhenBlank() throws {
    let repository = PM2Repository()
    let request = StartRequest(
        name: "api",
        scriptPath: "/Users/run/project/server.js",
        workingDirectory: "/Users/run/project",
        argumentsText: "",
        interpreter: "   ",
        instances: 1,
        watch: false
    )

    let arguments = try repository.buildStartArguments(from: request)

    XCTAssertFalse(arguments.contains("--interpreter"))
}
```

- [ ] **Step 2: Run the full focused verification**

Run: `swift test --filter StartRequestCommandTests && swift build`
Expected: all passing
