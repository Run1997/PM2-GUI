#!/bin/zsh

set -euo pipefail

ICONSET_DIR="Packaging/AppIcon.iconset"
OUTPUT_ICNS="Packaging/AppIcon.icns"
BASE_PNG="${ICONSET_DIR}/icon-base-1024.png"

require_tool() {
  local tool="$1"

  if ! command -v "${tool}" >/dev/null 2>&1; then
    echo "Required tool not found: ${tool}" >&2
    exit 1
  fi
}

require_tool swift
require_tool sips
require_tool iconutil

mkdir -p "${ICONSET_DIR}"
rm -f "${ICONSET_DIR}"/*.png(N) "${OUTPUT_ICNS}"

swift ./scripts/generate-app-icon.swift "${BASE_PNG}" 1024

sips -z 16 16     "${BASE_PNG}" --out "${ICONSET_DIR}/icon_16x16.png" >/dev/null
sips -z 32 32     "${BASE_PNG}" --out "${ICONSET_DIR}/icon_16x16@2x.png" >/dev/null
sips -z 32 32     "${BASE_PNG}" --out "${ICONSET_DIR}/icon_32x32.png" >/dev/null
sips -z 64 64     "${BASE_PNG}" --out "${ICONSET_DIR}/icon_32x32@2x.png" >/dev/null
sips -z 128 128   "${BASE_PNG}" --out "${ICONSET_DIR}/icon_128x128.png" >/dev/null
sips -z 256 256   "${BASE_PNG}" --out "${ICONSET_DIR}/icon_128x128@2x.png" >/dev/null
sips -z 256 256   "${BASE_PNG}" --out "${ICONSET_DIR}/icon_256x256.png" >/dev/null
sips -z 512 512   "${BASE_PNG}" --out "${ICONSET_DIR}/icon_256x256@2x.png" >/dev/null
cp "${BASE_PNG}" "${ICONSET_DIR}/icon_512x512.png"
cp "${BASE_PNG}" "${ICONSET_DIR}/icon_512x512@2x.png"
rm -f "${BASE_PNG}"

iconutil -c icns "${ICONSET_DIR}" -o "${OUTPUT_ICNS}"

echo "Generated iconset: ${ICONSET_DIR}"
echo "Generated icon: ${OUTPUT_ICNS}"
