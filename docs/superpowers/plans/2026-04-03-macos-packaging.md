# macOS Packaging Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a repeatable command-line packaging flow that produces both `dist/PM2GUI.app` and `dist/PM2GUI.dmg` from the existing SwiftPM app target.

**Architecture:** Build the release executable with SwiftPM, wrap it into a minimal macOS application bundle using a plist template, then create a DMG from that bundle with macOS-native tooling. Keep the flow repository-local and unsigned.

**Tech Stack:** Swift Package Manager, POSIX shell, macOS `plutil`, macOS `hdiutil`

---

### Task 1: Add Packaging Assets

**Files:**
- Create: `Packaging/Info.plist.template`

- [ ] **Step 1: Add the plist template**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleExecutable</key>
  <string>__EXECUTABLE_NAME__</string>
  <key>CFBundleIdentifier</key>
  <string>__BUNDLE_IDENTIFIER__</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>__APP_NAME__</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>__VERSION__</string>
  <key>CFBundleVersion</key>
  <string>__BUILD_NUMBER__</string>
  <key>LSMinimumSystemVersion</key>
  <string>14.0</string>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
```

- [ ] **Step 2: Validate the template structure**

Run: `plutil -lint Packaging/Info.plist.template`
Expected: `OK`

### Task 2: Add Packaging Script

**Files:**
- Create: `scripts/package-macos-app.sh`

- [ ] **Step 1: Write the packaging script**

```bash
#!/bin/zsh
set -euo pipefail

APP_NAME="PM2GUI"
EXECUTABLE_NAME="PM2GUI"
BUNDLE_IDENTIFIER="${BUNDLE_IDENTIFIER:-local.pm2gui.app}"
VERSION="${VERSION:-0.1.0}"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
DIST_DIR="dist"
APP_BUNDLE_PATH="${DIST_DIR}/${APP_NAME}.app"
DMG_PATH="${DIST_DIR}/${APP_NAME}.dmg"
TEMPLATE_PATH="Packaging/Info.plist.template"

command -v swift >/dev/null
command -v plutil >/dev/null
command -v hdiutil >/dev/null

swift build -c release

RELEASE_BINARY=""
for candidate in \
  ".build/apple/Products/Release/${EXECUTABLE_NAME}" \
  ".build/arm64-apple-macosx/release/${EXECUTABLE_NAME}" \
  ".build/x86_64-apple-macosx/release/${EXECUTABLE_NAME}"
do
  if [[ -f "${candidate}" ]]; then
    RELEASE_BINARY="${candidate}"
    break
  fi
done

if [[ -z "${RELEASE_BINARY}" ]]; then
  echo "Release binary not found." >&2
  exit 1
fi

rm -rf "${APP_BUNDLE_PATH}" "${DMG_PATH}"
mkdir -p "${APP_BUNDLE_PATH}/Contents/MacOS"
mkdir -p "${APP_BUNDLE_PATH}/Contents/Resources"

cp "${RELEASE_BINARY}" "${APP_BUNDLE_PATH}/Contents/MacOS/${EXECUTABLE_NAME}"
chmod +x "${APP_BUNDLE_PATH}/Contents/MacOS/${EXECUTABLE_NAME}"

sed \
  -e "s|__APP_NAME__|${APP_NAME}|g" \
  -e "s|__EXECUTABLE_NAME__|${EXECUTABLE_NAME}|g" \
  -e "s|__BUNDLE_IDENTIFIER__|${BUNDLE_IDENTIFIER}|g" \
  -e "s|__VERSION__|${VERSION}|g" \
  -e "s|__BUILD_NUMBER__|${BUILD_NUMBER}|g" \
  "${TEMPLATE_PATH}" > "${APP_BUNDLE_PATH}/Contents/Info.plist"

plutil -lint "${APP_BUNDLE_PATH}/Contents/Info.plist" >/dev/null

hdiutil create \
  -volname "${APP_NAME}" \
  -srcfolder "${APP_BUNDLE_PATH}" \
  -ov \
  -format UDZO \
  "${DMG_PATH}" >/dev/null

echo "App bundle: ${APP_BUNDLE_PATH}"
echo "Disk image: ${DMG_PATH}"
```

- [ ] **Step 2: Make the script executable**

Run: `chmod +x scripts/package-macos-app.sh`
Expected: no output

- [ ] **Step 3: Run the script and verify outputs**

Run: `./scripts/package-macos-app.sh`
Expected: prints both output paths and exits `0`

### Task 3: Document Usage

**Files:**
- Modify: `README.md`

- [ ] **Step 1: Add a packaging section**

```md
## Package For macOS

To build a local unsigned app bundle and DMG:

```bash
./scripts/package-macos-app.sh
```

Outputs:

- `dist/PM2GUI.app`
- `dist/PM2GUI.dmg`

You can drag `PM2GUI.app` into `Applications`, or open the DMG and copy the app from there.
```

- [ ] **Step 2: Verify the README references the real script path**

Run: `rg -n "package-macos-app\\.sh|dist/PM2GUI\\.(app|dmg)" README.md`
Expected: matching lines in the packaging section

### Task 4: End-to-End Verification

**Files:**
- Verify only

- [ ] **Step 1: Lint the plist template**

Run: `plutil -lint Packaging/Info.plist.template`
Expected: `OK`

- [ ] **Step 2: Run the packaging script**

Run: `./scripts/package-macos-app.sh`
Expected: build succeeds and both output paths are printed

- [ ] **Step 3: Verify packaged artifacts exist**

Run: `ls -ld dist/PM2GUI.app dist/PM2GUI.dmg`
Expected: both paths exist

- [ ] **Step 4: Verify the bundle metadata**

Run: `plutil -p dist/PM2GUI.app/Contents/Info.plist`
Expected: shows the expected bundle keys and values
