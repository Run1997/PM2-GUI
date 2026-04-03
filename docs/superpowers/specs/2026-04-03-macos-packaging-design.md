# macOS Packaging Design

## Scope

Add a local packaging workflow for this Swift Package based macOS app so the repository can produce:

- a runnable `PM2GUI.app`
- a distributable `PM2GUI.dmg`

This design explicitly excludes:

- code signing
- notarization
- App Store distribution
- automatic versioning from git tags

The target use case is local installation on a Mac owned by the developer.

## Current Context

The repository builds successfully with `swift build -c release` and currently produces a release executable, not an application bundle or disk image. The project is opened from `Package.swift`, so relying on a traditional Xcode archive workflow would be less stable than packaging from the SwiftPM build output directly.

## Recommended Approach

Use a repository script to assemble a `.app` bundle from the SwiftPM release binary, then wrap that bundle into a `.dmg`.

This keeps the packaging flow aligned with the current project structure:

- build with `swift build -c release`
- create `dist/PM2GUI.app`
- generate `Contents/Info.plist`
- optionally copy an icon if one exists
- create `dist/PM2GUI.dmg` from the `.app`

## Alternatives Considered

### 1. Xcode Archive

Pros:

- familiar macOS workflow
- easier future path to signing and notarization

Cons:

- this repository is not organized as a standard `.xcodeproj`
- harder to automate reliably from the current structure
- unnecessary overhead for unsigned local packaging

### 2. Binary Only

Pros:

- simplest possible output

Cons:

- no Finder-friendly app bundle
- no drag-to-Applications distribution flow
- less aligned with normal macOS installation expectations

## Packaging Flow

### Application Bundle

The packaging script should create this structure:

```text
dist/PM2GUI.app/
  Contents/
    Info.plist
    MacOS/
      PM2GUI
    Resources/
```

The `Info.plist` should define:

- `CFBundleExecutable = PM2GUI`
- `CFBundleIdentifier = local.pm2gui.app`
- `CFBundleName = PM2GUI`
- `CFBundlePackageType = APPL`
- `CFBundleShortVersionString`
- `CFBundleVersion`
- `LSMinimumSystemVersion = 14.0`

### DMG

The `.dmg` should be created from the completed `.app` bundle using a standard macOS toolchain command such as `hdiutil create`.

The disk image does not need custom background art or a symlink layout for this first iteration. A straightforward image containing the `.app` is enough.

## Files To Add

- `scripts/package-macos-app.sh`
- `Packaging/Info.plist.template`
- README packaging instructions update

## Error Handling

The packaging script should fail fast when:

- the release binary is not found after build
- required macOS packaging tools are unavailable
- DMG creation fails

The script should print the final output paths for both `.app` and `.dmg`.

## Verification

Verification for this scope is:

1. `swift build -c release` succeeds
2. the packaging script exits successfully
3. `dist/PM2GUI.app` exists
4. `dist/PM2GUI.dmg` exists
5. `open dist/PM2GUI.app` launches the app on the local machine

## Constraints And Non-Goals

- Keep the workflow command-line based
- Avoid introducing Xcode project files
- Do not add signing-related configuration
- Do not add release automation yet
