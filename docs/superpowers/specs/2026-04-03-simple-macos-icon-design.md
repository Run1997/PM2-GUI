# Simple macOS Icon Design

**Goal:** add back a simple app icon that feels native on macOS, without the previous complex styling.

## Context

The previous icon pipeline and assets were removed. The app currently packages without any custom icon.

The user explicitly wants:

- a simple macOS app icon style
- no text on the icon
- no white outer ring or badge effect
- PM2 green as the primary color

## Options Considered

### Option 1: Terminal glyph on green rounded square

Pros:

- extremely clear as a developer tool
- easy to keep visually clean

Cons:

- generic
- less specific to PM2

### Option 2: Simple PM2-style node symbol on green rounded square

Pros:

- still simple
- visually tied to PM2/process management
- easy to render cleanly at small sizes

Cons:

- less “obvious” than a terminal glyph

### Option 3: Abstract geometric mark only

Pros:

- cleanest
- most native/iconic

Cons:

- loses PM2 meaning

## Selected Direction

Use **Option 2**.

The icon should be a rounded-square green macOS-style tile with:

- a subtle vertical green gradient
- no outer border ring
- a simple centered white process/network glyph
- very restrained highlight and shadow

## Implementation Notes

- Use a local script to generate the icon artwork directly, instead of depending on downloaded assets.
- Generate a standard `AppIcon.iconset` and compile `Packaging/AppIcon.icns`.
- Reconnect the packaging script so the bundled app uses the generated icon.

## Acceptance Criteria

- `Packaging/AppIcon.icns` can be generated locally
- `dist/PM2GUI.app` contains the icon resource
- the app bundle `Info.plist` sets `CFBundleIconFile`
- the icon appears as a simple green macOS-style app icon with no visible white outer ring
