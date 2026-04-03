# Simple macOS Icon Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Generate a simple PM2-themed macOS app icon and include it in packaged app bundles.

**Architecture:** Add a small local Swift script that draws the icon directly into PNG assets for a standard macOS iconset, then compiles `Packaging/AppIcon.icns` with `iconutil`. Re-enable icon copy logic in the packaging script so the generated icon is included in the `.app` and `.dmg`.

**Tech Stack:** Swift, AppKit, zsh, iconutil, macOS packaging script

---

### Task 1: Add a local icon generator

**Files:**
- Create: `scripts/build-app-icon.sh`
- Create: `scripts/generate-app-icon.swift`

- [ ] **Step 1: Add the generator script entrypoint**

Create a shell script that:

- creates `Packaging/AppIcon.iconset`
- runs the Swift generator for a 1024 base asset
- resizes derived PNGs with `sips`
- compiles `Packaging/AppIcon.icns` with `iconutil`

- [ ] **Step 2: Run the generator and verify output**

Run: `./scripts/build-app-icon.sh`
Expected: `Packaging/AppIcon.icns` exists

### Task 2: Re-enable packaging integration

**Files:**
- Modify: `scripts/package-macos-app.sh`

- [ ] **Step 1: Restore icon generation/copy**

Update the packaging script to:

- build the icon before bundle assembly
- copy `Packaging/AppIcon.icns` into `Contents/Resources/AppIcon.icns`
- set `CFBundleIconFile` to `AppIcon`

- [ ] **Step 2: Package and verify**

Run: `./scripts/package-macos-app.sh`
Expected: `dist/PM2GUI.app` and `dist/PM2GUI.dmg` exist, and the app bundle contains `Contents/Resources/AppIcon.icns`
