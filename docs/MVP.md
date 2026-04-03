# MVP

## Goals

Build a lightweight macOS app that makes common local PM2 workflows visible and usable without needing to memorize CLI commands.

## Non-Goals

- remote host management
- PM2 Deploy
- cluster-wide monitoring
- advanced charts and historical metrics
- full visual editor for every ecosystem field

## Target User

A macOS developer who runs Node.js services locally with PM2 and wants fast visibility into app status, logs, and common actions.

## Core User Flows

### 1. View current PM2 processes

The user opens the app and immediately sees:

- app name
- status
- cpu
- memory
- restart count
- uptime

### 2. Operate a process

The user selects a process and can:

- start
- stop
- restart
- reload
- delete

### 3. Inspect logs

The user opens logs for a process and can:

- switch between stdout and stderr
- tail recent lines
- auto-refresh
- filter by keyword
- clear logs

### 4. Start a new app

The user can:

- start from a script path
- import an `ecosystem.config.js`

### 5. Persist PM2 state

The user can:

- run `pm2 save`
- run `pm2 resurrect`
- view startup guidance

## MVP Screens

### Dashboard

Shows summary metrics:

- total apps
- online apps
- stopped apps
- errored apps

This page is optional in the very first code milestone. It should not block the process list.

### Processes

Main work area with:

- searchable process table
- status badges
- quick actions
- detail panel

### Logs

Dedicated log viewer with:

- process picker
- stdout/stderr tabs
- live tail
- filter field

### Settings

Environment and app behavior:

- pm2 binary path
- node binary path
- refresh interval
- log line limit
- PM2 home path display

## Command Mapping

### Read

- `pm2 jlist`
- `pm2 logs <id|name> --lines <n>`
- `pm2 ping`
- `pm2 prettylist`

### Process Actions

- `pm2 start`
- `pm2 stop`
- `pm2 restart`
- `pm2 reload`
- `pm2 delete`

### Persistence Actions

- `pm2 save`
- `pm2 resurrect`
- `pm2 startup`

## Acceptance Criteria

The MVP is complete when:

1. A user can launch the app and see all local PM2 processes.
2. A user can perform the common lifecycle actions without using Terminal.
3. A user can inspect logs for a selected process.
4. The app can detect and explain a missing `pm2` binary.
5. The app remains responsive while polling status and streaming logs.

## Risks

### Environment mismatch

GUI apps may not inherit the same shell `PATH` as Terminal, so `pm2` lookup must be explicit and diagnosable.

### PM2 output stability

Prefer JSON-producing commands when possible. Avoid depending on text table parsing.

### State drift

The user may run PM2 commands in Terminal while the GUI is open. The app should always re-sync from PM2 after actions.
