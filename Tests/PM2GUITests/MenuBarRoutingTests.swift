import XCTest
@testable import PM2GUI
import Foundation

@MainActor
final class MenuBarRoutingTests: XCTestCase {
    func testOpeningMainWindowFromMenuBarSelectsProcessesAndActivates() {
        let activationCount = NSLockCountBox()
        let model = AppModel(
            settings: .default,
            saveSettings: { _ in },
            activateApplication: { activationCount.increment() }
        )

        model.selectedSidebar = .settings

        model.openMainWindowFromMenuBar()

        XCTAssertEqual(model.selectedSidebar, .processes)
        XCTAssertEqual(activationCount.value, 1)
    }

    func testOpeningProcessesFromMenuBarSelectsProcessesAndActivates() {
        let activationCount = NSLockCountBox()
        let model = AppModel(
            settings: .default,
            saveSettings: { _ in },
            activateApplication: { activationCount.increment() }
        )

        model.selectedSidebar = .logs

        model.openProcessesFromMenuBar()

        XCTAssertEqual(model.selectedSidebar, .processes)
        XCTAssertEqual(activationCount.value, 1)
    }

    func testOpeningSettingsFromMenuBarSelectsSettingsSidebar() {
        let activationCount = NSLockCountBox()
        let model = AppModel(
            settings: .default,
            saveSettings: { _ in },
            activateApplication: { activationCount.increment() }
        )

        model.selectedSidebar = .processes

        model.openSettingsFromMenuBar()

        XCTAssertEqual(model.selectedSidebar, .settings)
        XCTAssertEqual(activationCount.value, 1)
    }

    func testOpeningLogsFromMenuBarSelectsLogsSidebarAndProcessIDs() throws {
        let activationCount = NSLockCountBox()
        let model = AppModel(
            settings: .default,
            saveSettings: { _ in },
            activateApplication: { activationCount.increment() }
        )
        let process = try fixtureProcess(pmID: 42, name: "api")
        model.processes = [process]

        model.openLogsFromMenuBar(for: process.id)

        XCTAssertEqual(model.selectedSidebar, .logs)
        XCTAssertEqual(model.selectedProcessID, process.id)
        XCTAssertEqual(model.selectedLogProcessID, process.id)
        XCTAssertEqual(activationCount.value, 1)
    }

    func testOpeningLogsFromMenuBarWithoutProcessIDSelectsLogsAndKeepsExistingIDs() {
        let activationCount = NSLockCountBox()
        let model = AppModel(
            settings: .default,
            saveSettings: { _ in },
            activateApplication: { activationCount.increment() }
        )
        model.selectedProcessID = "id:existing-process"
        model.selectedLogProcessID = "id:existing-log-process"
        model.selectedSidebar = .processes

        model.openLogsFromMenuBar(for: nil)

        XCTAssertEqual(model.selectedSidebar, .logs)
        XCTAssertEqual(model.selectedProcessID, "id:existing-process")
        XCTAssertEqual(model.selectedLogProcessID, "id:existing-log-process")
        XCTAssertEqual(activationCount.value, 1)
    }
}

private func fixtureProcess(pmID: Int, name: String) throws -> PM2Process {
    let json = """
    {
      "pm_id": \(pmID),
      "name": "\(name)",
      "monit": {
        "cpu": 0,
        "memory": 1024
      },
      "pm2_env": {
        "status": "online",
        "restart_time": 0,
        "pm_uptime": 1711957000000,
        "pm_exec_path": "/tmp/\(name).js",
        "pm_cwd": "/tmp",
        "instances": 1,
        "exec_mode": "fork",
        "watch": false
      }
    }
    """

    return try JSONDecoder().decode(PM2Process.self, from: Data(json.utf8))
}

private final class NSLockCountBox: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0

    func increment() {
        lock.lock()
        count += 1
        lock.unlock()
    }

    var value: Int {
        lock.lock()
        let value = count
        lock.unlock()
        return value
    }
}
