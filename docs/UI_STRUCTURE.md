# UI Structure

## Navigation

Use a sidebar-based macOS layout.

Primary items:

- `Processes`
- `Logs`
- `Settings`

Optional later:

- `Dashboard`
- `History`

## Processes Screen

Recommended layout:

- top toolbar
- process table in the center
- detail panel on the right

### Toolbar

- refresh
- start new app
- import ecosystem
- search field
- filter by status

### Process Table Columns

- name
- status
- cpu
- memory
- restarts
- uptime

### Detail Panel Sections

- overview
- actions
- runtime info
- paths
- recent logs preview

## Logs Screen

Recommended layout:

- process selector at top
- stdout and stderr segmented control
- live log area
- filter input
- auto-scroll toggle
- clear logs action

## Settings Screen

Recommended sections:

- binary paths
- PM2 diagnostics
- polling behavior
- log defaults

## Empty States

Design these intentionally:

- PM2 not found
- no processes found
- no logs available
- command failed

The first version should explain what the user can do next instead of showing generic placeholders.
