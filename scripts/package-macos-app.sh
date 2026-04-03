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
ICON_PATH="Packaging/AppIcon.icns"

require_tool() {
  local tool="$1"

  if ! command -v "${tool}" >/dev/null 2>&1; then
    echo "Required tool not found: ${tool}" >&2
    exit 1
  fi
}

find_release_binary() {
  local candidates=(
    ".build/apple/Products/Release/${EXECUTABLE_NAME}"
    ".build/arm64-apple-macosx/release/${EXECUTABLE_NAME}"
    ".build/x86_64-apple-macosx/release/${EXECUTABLE_NAME}"
  )
  local candidate

  for candidate in "${candidates[@]}"; do
    if [[ -f "${candidate}" ]]; then
      echo "${candidate}"
      return 0
    fi
  done

  return 1
}

require_tool swift
require_tool plutil
require_tool hdiutil

if [[ ! -f "${TEMPLATE_PATH}" ]]; then
  echo "Missing plist template: ${TEMPLATE_PATH}" >&2
  exit 1
fi

echo "Building app icon..."
./scripts/build-app-icon.sh

echo "Building release binary..."
swift build -c release

RELEASE_BINARY="$(find_release_binary || true)"
if [[ -z "${RELEASE_BINARY}" ]]; then
  echo "Release binary not found after build." >&2
  exit 1
fi

echo "Preparing app bundle..."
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

cp "${ICON_PATH}" "${APP_BUNDLE_PATH}/Contents/Resources/AppIcon.icns"
/usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon" "${APP_BUNDLE_PATH}/Contents/Info.plist" 2>/dev/null || \
/usr/libexec/PlistBuddy -c "Set :CFBundleIconFile AppIcon" "${APP_BUNDLE_PATH}/Contents/Info.plist"

plutil -lint "${APP_BUNDLE_PATH}/Contents/Info.plist" >/dev/null

echo "Creating DMG..."
DMG_STAGING_DIR="$(mktemp -d "${TMPDIR:-/tmp}/pm2gui-dmg.XXXXXX")"
trap 'rm -rf "${DMG_STAGING_DIR}"' EXIT
ditto "${APP_BUNDLE_PATH}" "${DMG_STAGING_DIR}/${APP_NAME}.app"

hdiutil create \
  -volname "${APP_NAME}" \
  -srcfolder "${DMG_STAGING_DIR}" \
  -ov \
  -format UDZO \
  "${DMG_PATH}" >/dev/null

echo "App bundle: ${APP_BUNDLE_PATH}"
echo "Disk image: ${DMG_PATH}"
