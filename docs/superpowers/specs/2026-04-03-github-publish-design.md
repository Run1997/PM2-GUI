# GitHub Publish Design

## Goal

Publish the current PM2 GUI project to the new GitHub repository `git@github.com:Run1997/PM2-GUI.git` with a repository-facing `README.md`, while excluding local cache directories and keeping packaged macOS artifacts in source control.

## Scope

Include:

- source code
- tests
- docs
- scripts
- packaging assets
- packaged outputs in `dist/`

Exclude:

- `.swiftpm/`
- `.build/`
- `.DS_Store`
- other local cache / generated metadata

## README Direction

The README should be written for GitHub visitors rather than internal planning. It should explain:

- what the app is
- who it is for
- major features
- how to install the unsigned build
- how to build from source
- how to use the interpreter field for commands like `gitnexus mcp`

## Git Strategy

- keep `main` as the initial published branch
- add `origin` pointing to `git@github.com:Run1997/PM2-GUI.git`
- create the first commit from the current working tree
- push directly to `origin/main`

## Non-Goals

- creating GitHub Releases
- setting up signing / notarization
- cleaning or refactoring unrelated project files before publish
