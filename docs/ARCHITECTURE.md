# Architecture

## Principles

- keep the app lightweight
- prefer official PM2 CLI behavior over custom background services
- keep the UI reactive but simple
- tolerate state changes caused outside the app

## App Layers

### 1. PM2CommandRunner

Responsible for launching shell processes and capturing output.

Responsibilities:

- resolve the configured `pm2` path
- execute commands asynchronously
- return stdout, stderr, and exit code
- surface errors with actionable messages

Suggested Swift types:

- `CommandResult`
- `CommandError`
- `PM2CommandRunner`

### 2. PM2Repository

Provides higher-level operations for the rest of the app.

Responsibilities:

- fetch process list
- fetch logs
- start apps
- stop, restart, reload, delete apps
- run daemon-level actions

Suggested API:

- `fetchProcesses()`
- `startApp(request:)`
- `stopProcess(id:)`
- `restartProcess(id:)`
- `reloadProcess(id:)`
- `deleteProcess(id:)`
- `fetchLogs(target:kind:lines:)`
- `saveState()`
- `resurrectState()`
- `fetchEnvironmentDiagnostics()`

### 3. Models

Use typed models for PM2 output instead of passing dictionaries into views.

Core model candidates:

- `PM2Process`
- `PM2Monit`
- `PM2Environment`
- `PM2LogEntry`
- `PM2DaemonStatus`
- `EnvironmentDiagnostics`

### 4. AppState

Holds observable UI state and lifecycle tasks.

Responsibilities:

- polling timer management
- selected process
- log stream state
- screen-level loading and error states

Suggested observable roots:

- `ProcessListStore`
- `LogStore`
- `SettingsStore`
- `DiagnosticsStore`

### 5. Views

SwiftUI screens and components.

Suggested views:

- `SidebarView`
- `ProcessesView`
- `ProcessTableView`
- `ProcessDetailView`
- `LogsView`
- `SettingsView`
- `DiagnosticsBanner`

## Data Flow

1. View triggers action.
2. Store calls repository.
3. Repository uses command runner.
4. Command runner executes `pm2`.
5. Repository parses output into typed models.
6. Store updates observable state.
7. SwiftUI redraws.

## Polling Strategy

Use lightweight polling instead of building a custom event bridge in v1.

Recommended defaults:

- process refresh interval: 2 to 3 seconds
- log refresh interval: 1 second for live view
- manual refresh button: always available

## Error Handling

Error messages should be actionable, not generic.

Examples:

- `pm2 binary not found. Set the PM2 path in Settings.`
- `The selected process no longer exists. Refreshing process list.`
- `PM2 command failed with exit code 1. See stderr for details.`

## Project Structure

Suggested Xcode group layout:

```text
PM2GUI/
  App/
  Features/
    Processes/
    Logs/
    Settings/
    Diagnostics/
  Core/
    Commands/
    Models/
    Services/
    Utilities/
  Resources/
```

## First Technical Milestone

The first coding milestone should stop at:

1. settings-backed command runner
2. `pm2 jlist` parsing
3. process list rendering
4. process actions
5. simple log tailing

That milestone is enough to validate the product direction.
