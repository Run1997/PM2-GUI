# Menu Bar Extra Design

**Goal:** add a lightweight macOS menu bar entry for PM2 GUI so the user can view PM2 status and run common actions without first opening the main window.

## Context

The app currently launches as a standard macOS windowed app through [PM2GUIApp.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/App/PM2GUIApp.swift) and keeps most runtime state in [AppModel.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/App/AppModel.swift).

The existing app already supports:

- PM2 diagnostics and auto-discovery
- process list refresh
- per-process actions
- global PM2 actions such as `save`, `resurrect`, and `startup`
- settings persistence

The user wants the same product to also be usable from the macOS menu bar, with:

- status overview
- global quick actions
- per-process quick actions

The user does **not** want the menu bar entry to become a second full application UI.

## Product Intent

The menu bar feature should make PM2 GUI feel available at all times while staying lightweight.

The menu bar interaction should optimize for:

- checking whether PM2 is healthy
- seeing whether managed apps are online, stopped, or errored
- quickly starting, stopping, restarting, or reloading a process
- quickly opening the main app when deeper work is needed

It should not optimize for:

- long-form logs
- complex forms
- multi-step setup flows
- deeply nested navigation

## Approaches Considered

### Approach 1: Menu Only

Use a single `MenuBarExtra` with summary rows and nested process menus.

Pros:

- simplest implementation
- fully native
- smallest code surface

Cons:

- process-heavy setups become crowded
- difficult to extend cleanly
- feedback and loading states are cramped

### Approach 2: Menu Bar Extra + Lightweight Panel

Use `MenuBarExtra` as the primary entry, but show a compact custom SwiftUI panel inside it rather than a long command-only menu.

Pros:

- keeps the interaction compact but readable
- supports a short process list with inline actions
- leaves space for lightweight feedback and empty states

Cons:

- more state modeling than a command-only menu
- still needs discipline to avoid turning into a second main window

### Approach 3: Separate Agent App Style Menu Bar Utility

Introduce a second app mode that can live only in the menu bar and optionally hide the dock app.

Pros:

- strongest menu bar identity
- can feel highly native for power users

Cons:

- much more app lifecycle complexity
- risk of breaking existing launch behavior
- unnecessary for the first version

## Selected Approach

Use **Approach 2**.

The first version should add a `MenuBarExtra` with a compact custom content view. The main window remains the primary full interface, while the menu bar acts as a quick control surface.

## Functional Design

### 1. Menu Bar Entry

The app adds a menu bar icon using a monochrome template symbol rather than the colorful app icon. This keeps the menu bar item aligned with macOS conventions in both light and dark appearance.

The menu bar item should remain visible while the app is running.

### 2. Summary Section

The top of the menu bar content shows a compact summary:

- PM2 reachable or unavailable
- total process count
- online count
- stopped count
- errored count
- last refresh time

If PM2 is unavailable, this section becomes the primary state and explains the issue in one short line.

### 3. Global Actions Section

The menu bar provides these global actions:

- Refresh
- Save
- Resurrect
- Startup
- Open Main Window
- Open Settings

These actions should reuse the existing PM2 repository behavior and settings.

### 4. Process List Section

The menu bar shows a short process list using the current process snapshot.

Each row includes:

- process name
- status dot or status label
- one short secondary detail such as uptime or restart count

Each row exposes lightweight actions:

- Start
- Stop
- Restart
- Reload
- Open Logs In Main Window

The menu bar should not embed a log viewer.

### 5. Feedback Section

The bottom area shows brief feedback for:

- action in progress
- action success
- action failure

This feedback should be short-lived for success and persistent for failure until the next refresh or action.

## Interaction Rules

- Opening the menu bar triggers a refresh if the cached state is stale.
- While the menu bar is open, it may run light periodic refreshes.
- When the menu bar closes, periodic refresh stops.
- Any action that mutates PM2 state triggers an immediate refresh after completion.
- If a process action fails, the process list remains visible and an error message is shown in the feedback area.
- If PM2 is missing, the menu bar still opens and prominently offers `Open Settings`.

## State Model

The menu bar should not directly duplicate the entire window UI state.

Introduce a dedicated menu bar state model that:

- reads shared settings
- reuses the same `PM2Repository`
- maintains its own summary snapshot and lightweight feedback
- can request the main `AppModel` to open a window or focus a process when needed

This keeps responsibilities clear:

- `AppModel` remains the main-window state owner
- menu bar model owns compact status and action presentation
- repository remains the single PM2 command gateway

## File Boundaries

Recommended additions:

- extend [PM2GUIApp.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/App/PM2GUIApp.swift) to declare `MenuBarExtra`
- add a dedicated menu bar model under `Sources/PM2GUI/App/` or `Sources/PM2GUI/Features/MenuBar/`
- add a dedicated SwiftUI view for the menu bar content
- add a small helper for opening the main window to a selected section or process

Recommended reuse:

- keep using [AppModel.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/App/AppModel.swift) for shared app routing and settings persistence
- keep using the existing PM2 repository for command execution

## Non-Goals For V1

The first menu bar release should not include:

- embedded live logs
- process creation/import forms inside the menu bar
- deep diagnostics drill-down
- large scroll-heavy layouts
- dockless/background-only app mode

## Risks

### State duplication

If the menu bar reuses `AppModel` directly, the code may become tightly coupled to window concerns. A separate lightweight menu bar model reduces that risk.

### Overgrown menu bar UI

If too many actions or details are added, the menu bar view will become harder to scan than simply opening the app. The feature must stay intentionally narrow.

### App lifecycle confusion

Changing the app into a pure menu bar app would introduce activation policy and window management complexity. V1 should keep the current regular app lifecycle.

## Acceptance Criteria

- a menu bar icon appears while the app is running
- opening it shows summary, global actions, and process rows
- process and global actions execute without requiring the main window first
- `Open Main Window` and `Open Settings` route into the existing app UI
- failures are visible from the menu bar without forcing the user to inspect logs
- the menu bar implementation stays lightweight and does not duplicate full-screen functionality
