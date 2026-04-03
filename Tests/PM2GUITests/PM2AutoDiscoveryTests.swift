import XCTest
@testable import PM2GUI

final class PM2AutoDiscoveryTests: XCTestCase {
    func testDiscoverPM2PathPrefersShellLookup() async {
        let repository = PM2Repository(
            runner: StubShellCommandRunner(shellResults: [
                "command -v pm2": .success("/custom/bin/pm2\n")
            ]),
            isExecutableFile: { _ in false }
        )

        let resolved = await repository.discoverPM2BinaryPath(settings: .default)

        XCTAssertEqual(resolved, "/custom/bin/pm2")
    }

    func testDiscoverPM2PathFallsBackToCommonHomebrewLocation() async {
        let repository = PM2Repository(
            runner: StubShellCommandRunner(shellResults: [
                "command -v pm2": .failure
            ]),
            isExecutableFile: { $0 == "/opt/homebrew/bin/pm2" }
        )

        let resolved = await repository.discoverPM2BinaryPath(settings: .default)

        XCTAssertEqual(resolved, "/opt/homebrew/bin/pm2")
    }

    func testDiscoverPM2PathUsesNVMDefaultAliasWhenAvailable() async {
        let repository = PM2Repository(
            runner: StubShellCommandRunner(shellResults: [
                "command -v pm2": .failure
            ]),
            isExecutableFile: { $0 == "/Users/test/.nvm/versions/node/v22.16.0/bin/pm2" },
            homeDirectoryPath: "/Users/test",
            readTextFile: { path in
                path == "/Users/test/.nvm/alias/default" ? "v22.16.0\n" : nil
            }
        )

        let resolved = await repository.discoverPM2BinaryPath(settings: .default)

        XCTAssertEqual(resolved, "/Users/test/.nvm/versions/node/v22.16.0/bin/pm2")
    }

    func testDiscoverPM2PathReturnsNilWhenNothingIsFound() async {
        let repository = PM2Repository(
            runner: StubShellCommandRunner(shellResults: [
                "command -v pm2": .failure
            ]),
            isExecutableFile: { _ in false }
        )

        let resolved = await repository.discoverPM2BinaryPath(settings: .default)

        XCTAssertNil(resolved)
    }

    @MainActor
    func testAutoConfigurePM2IfNeededDoesNotOverwriteExistingConfiguredPath() async {
        let repository = PM2Repository(
            runner: StubShellCommandRunner(shellResults: [
                "command -v pm2": .success("/custom/bin/pm2\n")
            ]),
            isExecutableFile: { _ in false }
        )
        let originalSettings = AppSettings(
            language: .english,
            pm2BinaryPath: "/already/configured/pm2",
            nodeBinaryPath: nil,
            pm2HomePath: nil,
            refreshIntervalSeconds: 3,
            logTailLineCount: 200,
            autoRefreshLogs: true
        )
        let settingsCapture = SettingsCapture()
        let model = AppModel(
            settings: originalSettings,
            repository: repository,
            saveSettings: { settingsCapture.value = $0 }
        )

        await model.autoConfigurePM2IfNeeded()

        XCTAssertEqual(model.settings.pm2BinaryPath, "/already/configured/pm2")
        XCTAssertNil(settingsCapture.value)
    }
}

private final class SettingsCapture: @unchecked Sendable {
    var value: AppSettings?
}
