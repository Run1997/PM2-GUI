# PM2 Auto Discovery Design

## Scope

Add automatic PM2 path discovery so the app can recover from an empty PM2 configuration without forcing the user to manually locate and enter the binary path.

This design covers:

- discovering a usable `pm2` binary path when `settings.pm2BinaryPath` is empty
- writing the discovered path back into persisted app settings
- immediately using the discovered path for diagnostics and PM2 actions
- showing a success feedback message after auto-configuration

This design does not cover:

- code signing or packaging changes
- a first-run onboarding flow
- automatic Node path persistence
- a path picker or user confirmation dialog

## Current Context

The current app behavior is split across three layers:

- [PM2Repository.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/Core/Repository/PM2Repository.swift) resolves configured binary paths and falls back to `command -v pm2`
- [AppModel.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/App/AppModel.swift) runs diagnostics during startup and uses the result to decide whether the app is usable
- [SettingsView.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/Features/Settings/SettingsView.swift) only exposes manual text fields for PM2, Node, and PM2 home paths

In a packaged macOS app, the GUI process may not inherit the same shell environment as Terminal, so `command -v pm2` can fail even when PM2 is installed and usable from the command line. That leaves the user with a warning and no self-healing path.

## Recommended Approach

Add a repository-level discovery method and call it from app startup before diagnostics.

Flow:

1. If the user already configured `settings.pm2BinaryPath`, keep it unchanged.
2. If the setting is empty, try to discover PM2 automatically.
3. If discovery succeeds, write the path into `settings.pm2BinaryPath`.
4. Persist the updated settings immediately with `AppSettingsStore.save`.
5. Show a non-error feedback message so the user understands the app repaired itself.
6. Continue with the existing diagnostics and process-refresh flow.

This keeps path resolution logic in the repository layer and keeps persistence and user feedback in the app model, which matches the current architecture.

## Alternatives Considered

### 1. Add a Settings Button Only

Pros:

- minimal UI change
- explicit user action

Cons:

- the user still hits a broken first-run experience
- the app remains unusable until the user discovers the button and clicks it

### 2. Auto-Discover At Runtime But Do Not Save

Pros:

- fewer persisted side effects

Cons:

- the app must rediscover PM2 on every launch
- the settings UI still appears misconfigured
- diagnostics become harder to explain

### 3. Auto-Discover And Persist On Startup

Pros:

- removes manual setup for the common case
- keeps diagnostics, settings, and runtime behavior aligned
- does not overwrite explicit user configuration

Cons:

- startup performs a small amount of extra discovery work

This is the recommended option.

## Discovery Strategy

Discovery should stay conservative and deterministic.

Order:

1. Run `command -v pm2` in the current shell environment.
2. If that fails, check common Homebrew install paths:
   - `/opt/homebrew/bin/pm2`
   - `/usr/local/bin/pm2`
3. Return the first executable path found.

This first iteration intentionally excludes deep recursive searches such as scanning all NVM-managed Node installations. That would increase complexity and ambiguity without being necessary for the most common macOS setups.

## Architecture

### Repository Layer

[PM2Repository.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/Core/Repository/PM2Repository.swift) should gain a dedicated PM2 discovery method, separate from the existing generic binary resolver.

Responsibilities:

- try shell lookup
- try a short list of well-known fallback paths
- return the resolved path or `nil`

The existing `resolveBinary` function should continue to validate explicit user configuration and support general diagnostics. Auto-discovery should be a separate intent, not hidden inside every resolution path.

### App Model Layer

[AppModel.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/App/AppModel.swift) should run an `autoConfigurePM2IfNeeded()` step during startup and before full diagnostics.

Responsibilities:

- skip discovery when `settings.pm2BinaryPath` is already set
- request discovery from the repository
- update in-memory settings on success
- persist settings immediately
- emit a success feedback banner

This keeps mutation and user feedback out of the repository.

### UI Layer

[SettingsView.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/Features/Settings/SettingsView.swift) does not need new controls for the first iteration. The existing PM2 path field will reflect the discovered persisted value automatically.

Only localization needs to expand so the app can describe the auto-configuration event clearly.

## User Experience

Expected behavior:

- the user opens the app
- PM2 is installed on the machine but not manually configured in the app
- the app finds PM2 automatically
- the settings now contain the discovered path
- diagnostics become reachable without manual editing
- a success banner explains that PM2 was auto-configured

If PM2 still cannot be found, the current diagnostics warning remains in place.

## Error Handling

- Never overwrite a non-empty user-configured PM2 path automatically.
- If discovery fails, do nothing and allow current diagnostics messaging to continue.
- If persistence fails, the app should still keep the in-memory path for the current session if possible, but the first implementation can rely on the existing `AppSettingsStore.save` behavior, which is silent on encoding failure.
- If a discovered path is no longer executable by the time diagnostics run, the existing validation path should surface that failure.

## Testing

Add focused tests for repository-level discovery behavior.

Required coverage:

- returns the shell-discovered PM2 path when available
- falls back to `/opt/homebrew/bin/pm2` when shell lookup fails and the file exists
- returns `nil` when neither shell lookup nor fallback paths succeed
- does not overwrite an existing configured PM2 path in the app model flow

The first three can be covered with repository discovery tests using an injectable command runner and executable-file checker. The fourth can be covered at the app model level or by structuring the app-model helper so its behavior is easy to verify.

## Constraints And Non-Goals

- keep the change local to PM2 auto-discovery
- preserve current manual settings editing
- do not expand this change into generalized environment management
- do not add modal prompts or chooser UI
