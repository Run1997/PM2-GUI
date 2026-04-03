# Project Status

Last updated: 2026-04-01

## Current Position

The project is now a runnable macOS SwiftUI app prototype that can be opened in Xcode from [`Package.swift`](../Package.swift).

The app is no longer just a planning skeleton. Core PM2 control flows are connected and verified with build and test runs.

## Implemented

### Project and Tooling

- Swift Package based macOS app structure
- Xcode-openable app target layout
- local Git repository initialized
- GitHub issue templates and PR template
- GitHub Actions workflow for `swift build` and `swift test`

### Core App Structure

- sidebar navigation
- process screen
- logs screen
- settings screen
- top feedback banner for success, warning, and error states

### PM2 Integration

- PM2 environment diagnostics
- configurable absolute paths for `pm2`, `node`, and `PM2_HOME`
- `pm2 jlist` process loading and decoding
- process polling refresh loop
- process actions:
  - start
  - stop
  - restart
  - reload
  - delete
- PM2 persistence actions:
  - `save`
  - `resurrect`
  - `startup`
- log loading with stdout / stderr switching
- log flushing

### Start Flow

- start-new-app sheet
- choose script path
- choose working directory
- set app name
- set script arguments
- set instance count
- enable watch mode
- start command builder for PM2

### Safety and UX

- confirmation before destructive or high-impact actions
  - stop
  - reload
  - delete
  - flush logs
  - resurrect
- feedback messaging after actions
- PM2 missing-path diagnostics surfaced in UI

### Language Support

- in-app language switching
- supported languages:
  - English
  - 中文
- current localization coverage:
  - sidebar
  - process screen
  - logs screen
  - settings screen
  - alerts
  - top feedback messages
  - major diagnostics

### Tests

- PM2 process JSON decoding test
- start-request command construction test
- argument parsing test
- localization smoke test
- legacy settings decoding compatibility test

## Verified

These commands passed during the latest session:

```bash
swift build --scratch-path .build
swift test --scratch-path .build
```

## Known Limitations

- still a prototype, not a polished release app
- uses a Swift Package app layout instead of a traditional `.xcodeproj`
- logs are currently fetched via PM2 CLI calls, not a richer streaming/log-file bridge
- some lower-level/internal strings are still English-first even though primary UI is localized
- relative time strings are still system formatter output, not app-localized copy
- no onboarding flow yet for first-time PM2 path setup
- no persistent command history or audit trail yet
- no advanced ecosystem editor yet
- no remote host support

## Pending Work

### High Priority

- add first-run onboarding for PM2 / Node path setup
- improve logs page to be more reliable and more readable
- enrich process detail with:
  - environment info
  - log file paths
  - recent error summary
  - more PM2 runtime metadata
- improve error presentation for common PM2 failures

### Medium Priority

- localize remaining user-visible strings
- localize relative time display
- support ecosystem import validation and clearer error messages
- add manual refresh and action timestamps/history
- better empty states and guidance

### Later

- visual ecosystem editor
- dashboard summary page
- richer monitoring and trend charts
- remote machine support
- packaging / distribution

## Recommended Next Session

The best next task is:

1. finish the first-run onboarding flow for PM2 / Node path configuration
2. then improve the process detail panel and logs usability

That path will raise real usability faster than adding more PM2 surface area.
