# Logs Loading Overlay Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Remove log-view layout flicker by rendering log refresh loading feedback as an in-place overlay instead of a separate toolbar row.

**Architecture:** Keep the existing log refresh state in `AppModel`, but change `LogsView` so the log editor becomes the anchor for a compact overlay badge. Avoid model changes and keep verification focused on build success and visual stability.

**Tech Stack:** Swift, SwiftUI

---

### Task 1: Refactor Logs Loading Presentation

**Files:**
- Modify: `Sources/PM2GUI/Features/Logs/LogsView.swift`

- [ ] **Step 1: Remove the layout-shifting loading row from the toolbar**

```swift
private var toolbar: some View {
    HStack(spacing: 12) {
        // existing controls unchanged
    }
    .padding(16)
}
```

- [ ] **Step 2: Wrap the editor in an overlay container**

```swift
private var logsEditor: some View {
    TextEditor(text: .constant(model.filteredLogText))
        .font(.system(.body, design: .monospaced))
        .scrollContentBackground(.hidden)
        .padding(12)
        .background(Color.black.opacity(0.92))
        .foregroundStyle(Color.green.opacity(0.92))
        .overlay(alignment: .topTrailing) {
            if model.isLoadingLogs {
                ProgressView()
                    .controlSize(.small)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(12)
            }
        }
}
```

- [ ] **Step 3: Use the new editor view in the main layout**

```swift
var body: some View {
    VStack(spacing: 0) {
        toolbar
        Divider()
        logsEditor
    }
}
```

### Task 2: Verification

**Files:**
- Verify only

- [ ] **Step 1: Run a production build**

Run: `swift build -c release`
Expected: build completes successfully

- [ ] **Step 2: Confirm the logs view still compiles with existing refresh logic**

Run: `swift build`
Expected: build completes successfully
