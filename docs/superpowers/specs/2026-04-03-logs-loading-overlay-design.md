# Logs Loading Overlay Design

## Scope

Adjust the logs screen loading indicator so automatic refresh does not change layout height or cause the view to flash vertically.

This design covers:

- removing the layout-shifting loading row from the logs toolbar
- showing log refresh activity with a non-disruptive overlay inside the log viewer area
- keeping the current auto-refresh behavior and manual refresh action

This design does not cover:

- changes to the log polling interval
- log virtualization
- richer streaming or tailing infrastructure
- changes to process-list loading indicators

## Current Context

The logs screen is implemented in [LogsView.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/Features/Logs/LogsView.swift).

Current behavior:

- the toolbar is rendered above the log editor
- when `model.isLoadingLogs` becomes `true`, the view inserts a `ProgressView` on its own line below the toolbar
- `AppModel.runLogsLoop()` repeatedly calls `refreshLogs()`
- `refreshLogs()` toggles `isLoadingLogs` on every refresh cycle

Because the loading indicator is conditionally inserted as a dedicated row, the toolbar area changes height every time logs refresh. That causes visible vertical flicker during auto-refresh.

## Recommended Approach

Keep the loading state, but render it as an overlay anchored inside the log content area instead of as a normal layout row.

Flow:

1. Remove the conditional `ProgressView` row from the toolbar stack.
2. Wrap the log viewer in an overlay container.
3. When `model.isLoadingLogs` is true, show a compact loading badge in a fixed corner of the log area.
4. Keep the rest of the layout stable so repeated refreshes do not reflow the page.

This preserves refresh feedback while eliminating layout movement.

## Alternatives Considered

### 1. Reserve Permanent Space For The Progress Row

Pros:

- very small implementation

Cons:

- wastes vertical space even when idle
- still leaves a visually awkward extra strip above the logs

### 2. Remove Loading Feedback Entirely During Auto-Refresh

Pros:

- zero flicker
- simplest visual output

Cons:

- removes useful feedback for manual refresh too
- makes it harder to tell whether refresh is active

### 3. Use An In-Place Overlay

Pros:

- no layout shift
- preserves loading feedback
- minimal code change confined to the logs view

Cons:

- requires slightly more view composition than the current row

This is the recommended option.

## Architecture

### View Structure

[LogsView.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/Features/Logs/LogsView.swift) should keep the current toolbar and editor split, but the editor should become the anchor for a loading overlay.

Recommended shape:

- toolbar at the top
- divider
- log editor in a `ZStack` or `.overlay(alignment:)`
- compact loading indicator in the top trailing corner of the editor area

### Overlay Presentation

The loading indicator should:

- remain visually small
- use a subtle background so it stays readable on the dark log surface
- avoid obscuring large portions of the log text
- not capture excessive layout space

A compact `ProgressView` with padding and a translucent capsule or rounded-rectangle background is sufficient.

### Model Layer

No app-model behavior changes are required. The existing `isLoadingLogs` state already expresses the right signal; only the presentation is problematic.

## User Experience

Expected behavior:

- auto-refresh stays enabled
- logs continue to refresh on the current cadence
- the editor no longer jumps vertically on each refresh
- a small loading badge appears in place while refresh is active
- manual refresh uses the same visual treatment

## Testing

This change is primarily visual and view-structural. No model behavior changes are expected, so automated tests are optional for this iteration.

Verification should focus on:

- building successfully
- confirming the logs screen no longer shifts vertically during auto-refresh
- confirming the loading indicator still appears while refresh is in progress

## Constraints And Non-Goals

- keep the current refresh loop logic intact
- avoid broad refactoring of the logs screen
- keep the visual treatment lightweight and native to the current app
