# Data Models

## PM2Process

Represents one PM2 app entry from `pm2 jlist`.

Suggested fields:

- `id: Int`
- `name: String`
- `status: PM2ProcessStatus`
- `cpu: Double`
- `memoryBytes: UInt64`
- `restartCount: Int`
- `uptime: Date?`
- `scriptPath: String?`
- `workingDirectory: String?`
- `instances: Int?`
- `execMode: String?`
- `watchEnabled: Bool`

## PM2ProcessStatus

Use a constrained enum:

- `online`
- `stopped`
- `errored`
- `launching`
- `oneLaunchStatus`
- `unknown(String)`

## PM2Monit

Represents PM2 monitoring values.

Suggested fields:

- `cpu: Double`
- `memoryBytes: UInt64`

## PM2Environment

Represents selected PM2 process environment metadata.

Suggested fields:

- `pmExecPath: String?`
- `pmCwd: String?`
- `execInterpreter: String?`
- `nodeEnv: String?`
- `watch: Bool`
- `unstableRestarts: Int`
- `createdAt: Date?`

## PM2LogKind

Use an enum:

- `stdout`
- `stderr`

## PM2LogEntry

Suggested fields:

- `timestamp: Date?`
- `processName: String`
- `kind: PM2LogKind`
- `message: String`
- `rawLine: String`

## EnvironmentDiagnostics

Tracks whether the local runtime can support PM2 commands.

Suggested fields:

- `nodePath: String?`
- `pm2Path: String?`
- `pm2Home: String?`
- `nodeVersion: String?`
- `pm2Version: String?`
- `shellPath: String?`
- `isPM2Reachable: Bool`
- `diagnosticMessages: [String]`

## StartRequest

Used for app creation from the GUI.

Suggested fields:

- `name: String`
- `scriptPath: String`
- `workingDirectory: String?`
- `arguments: [String]`
- `instances: Int?`
- `watch: Bool`

## AppSettings

Suggested fields:

- `pm2BinaryPath: String?`
- `nodeBinaryPath: String?`
- `refreshIntervalSeconds: Double`
- `logTailLineCount: Int`
- `autoScrollLogs: Bool`

## Notes

- keep raw PM2 decoding isolated from view models
- normalize optional PM2 fields once in the repository layer
- avoid putting shell output strings directly into views
