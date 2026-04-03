# GitHub Setup

## Repository

Create a GitHub repository for this project and connect the local directory.

Recommended repository name:

- `pm2-gui`

Recommended default branches:

- `main`
- `develop`

## Branch Strategy

- `main`: release-ready code
- `develop`: integrated feature work
- `feature/<short-name>`: one issue or feature at a time
- `fix/<short-name>`: bug fixes

## Labels

Create these labels first:

- `type:feature`
- `type:bug`
- `type:docs`
- `type:infra`
- `priority:high`
- `priority:medium`
- `priority:low`
- `status:blocked`
- `status:needs-design`

## Milestones

Recommended first milestones:

1. `M1 - Foundation`
2. `M2 - Core PM2 Control`
3. `M3 - Logs and Diagnostics`

## Project Board

Use a GitHub Project with these columns:

- `Backlog`
- `Todo`
- `In Progress`
- `Review`
- `Done`

## Suggested Initial Issues

### Foundation

- initialize Xcode macOS app
- add app navigation shell
- add settings persistence
- add PM2 environment diagnostics

### Core PM2 Control

- build command runner
- parse `pm2 jlist`
- render process list
- implement process actions

### Logs and Diagnostics

- build live log viewer
- support stdout and stderr switching
- improve missing-path diagnostics
- show daemon actions

## Pull Request Rules

- one focused change per pull request
- every PR links an issue
- every PR includes manual verification notes
- no direct pushes to `main`

## CI

Add GitHub Actions after the Xcode project exists.

Suggested first workflow:

- build the macOS app target
- run unit tests
- fail on formatting or linting issues if adopted
