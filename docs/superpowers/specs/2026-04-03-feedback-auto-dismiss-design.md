# Feedback Auto Dismiss Design

## Scope

Adjust the top feedback banner so transient success messages dismiss themselves automatically, while warning and error messages remain visible until the user resolves or dismisses them.

This design covers:

- automatic dismissal for success feedback
- persistent warning and error feedback
- cancellation of stale auto-dismiss tasks when a newer feedback message replaces an older one

This design does not cover:

- feedback history
- toast stacking
- redesigned banner visuals
- changes to diagnostics warning behavior

## Current Context

The current banner is rendered in [ContentView.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/App/ContentView.swift) from `model.bannerFeedback`.

Feedback state currently behaves like this:

- [AppModel.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/App/AppModel.swift) stores `feedback`
- `setFeedback` assigns a new `FeedbackMessage`
- `clearFeedback` only clears it when the user clicks the close button
- [FeedbackMessage.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/Core/Support/FeedbackMessage.swift) does not define whether a message is transient or persistent

As a result, success messages such as "Settings Saved" stay pinned indefinitely even though they are informational rather than actionable.

## Recommended Approach

Move dismissal policy into the feedback model and keep scheduling in the app model.

Flow:

1. Each feedback kind defines whether it should auto-dismiss.
2. When the app model sets feedback, it cancels any prior dismissal task.
3. If the new feedback kind is transient, the app model schedules a delayed clear.
4. If a newer feedback replaces the old one before the delay expires, the old task must not clear the new message.
5. Warning and error feedback keep their current manual-dismiss behavior.

This keeps view code simple and centralizes feedback lifecycle rules in the same place that creates feedback.

## Alternatives Considered

### 1. Auto-dismiss all banner types

Pros:

- simplest implementation

Cons:

- errors and warnings can disappear before the user reads them
- worsens diagnosability

### 2. Implement dismissal in the SwiftUI view

Pros:

- minimal app model changes

Cons:

- lifecycle policy gets split between model and view
- harder to test reliably
- easier to accidentally clear the wrong message after a view refresh

### 3. Implement dismissal in the app model

Pros:

- single source of truth for feedback behavior
- easier cancellation and replacement logic
- straightforward to test

Cons:

- requires a small amount of scheduling state in the app model

This is the recommended option.

## Architecture

### Feedback Model

[FeedbackMessage.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/Core/Support/FeedbackMessage.swift) should define which kinds are transient.

Recommended policy:

- `success`: auto-dismiss after a short delay
- `warning`: persistent
- `error`: persistent

### App Model

[AppModel.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/App/AppModel.swift) should own one feedback dismissal task.

Responsibilities:

- cancel any existing dismissal task before setting a new feedback message
- schedule a delayed clear only when the new message is transient
- clear only if the feedback being dismissed is still the active message
- cancel the dismissal task when feedback is manually cleared

### View Layer

[ContentView.swift](/Users/run/xcodeProject/pm2-gui/Sources/PM2GUI/App/ContentView.swift) should remain mostly unchanged.

The close button should still appear for model-backed feedback, but success messages should disappear automatically without requiring a click.

## Testing

Required coverage:

- success feedback auto-dismisses after the configured delay
- error feedback does not auto-dismiss
- replacing feedback cancels the previous dismissal task so a stale task does not clear a newer message

To keep tests deterministic, the app model should allow injection of the delay policy so tests can use very short delays.

## Constraints And Non-Goals

- preserve current warning refresh action
- avoid introducing a new notification system
- keep the change localized to feedback lifecycle behavior
