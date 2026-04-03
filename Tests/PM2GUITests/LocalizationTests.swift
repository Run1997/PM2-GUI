import XCTest
@testable import PM2GUI

final class LocalizationTests: XCTestCase {
    func testChineseLocalizationReturnsChineseLabels() {
        let l10n = L10n(language: .chineseSimplified)

        XCTAssertEqual(l10n.processes, "进程")
        XCTAssertEqual(l10n.settings, "设置")
        XCTAssertEqual(l10n.refresh, "刷新")
        XCTAssertEqual(l10n.actionTitle(.restart), "重启")
    }

    func testStartSheetChineseCopyClarifiesExecutablePathAndInterpreterExample() {
        let l10n = L10n(language: .chineseSimplified)

        XCTAssertEqual(l10n.scriptPath, "脚本或可执行文件路径")
        XCTAssertEqual(l10n.scriptPathPrompt, "路径")
        XCTAssertEqual(l10n.interpreterPrompt, "例如：none")
        XCTAssertEqual(l10n.argumentsPrompt, "例如：mcp 或 --port 3000")
        XCTAssertTrue(l10n.startSheetHint.contains("gitnexus-mcp"))
        XCTAssertTrue(l10n.startSheetHint.contains("解释器填 none"))
    }

    func testStartSheetEnglishPromptsAreLocalized() {
        let l10n = L10n(language: .english)

        XCTAssertEqual(l10n.scriptPathPrompt, "Path")
        XCTAssertEqual(l10n.interpreterPrompt, "e.g. none")
        XCTAssertEqual(l10n.argumentsPrompt, "e.g. mcp or --port 3000")
    }

    func testStartAppSheetRendersVisibleFieldLabels() throws {
        let fileURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Sources/PM2GUI/Features/Processes/ProcessesView.swift")

        let source = try String(contentsOf: fileURL, encoding: .utf8)

        XCTAssertTrue(source.contains("fieldLabel(model.l10n.name)"))
        XCTAssertTrue(source.contains("fieldLabel(model.l10n.scriptPath)"))
        XCTAssertTrue(source.contains("fieldLabel(model.l10n.workingDirectory)"))
        XCTAssertTrue(source.contains("fieldLabel(model.l10n.interpreter)"))
        XCTAssertTrue(source.contains("fieldLabel(model.l10n.arguments)"))
    }

    func testLegacySettingsDecodeDefaultsLanguageWithoutLosingPaths() throws {
        let json = """
        {
          "pm2BinaryPath": "/tmp/pm2",
          "nodeBinaryPath": "/tmp/node",
          "pm2HomePath": "/tmp/.pm2",
          "refreshIntervalSeconds": 5,
          "logTailLineCount": 300,
          "autoRefreshLogs": false
        }
        """

        let decoded = try JSONDecoder().decode(AppSettings.self, from: Data(json.utf8))

        XCTAssertEqual(decoded.language, .english)
        XCTAssertEqual(decoded.pm2BinaryPath, "/tmp/pm2")
        XCTAssertEqual(decoded.nodeBinaryPath, "/tmp/node")
        XCTAssertEqual(decoded.pm2HomePath, "/tmp/.pm2")
        XCTAssertEqual(decoded.refreshIntervalSeconds, 5)
        XCTAssertEqual(decoded.logTailLineCount, 300)
        XCTAssertFalse(decoded.autoRefreshLogs)
    }
}
