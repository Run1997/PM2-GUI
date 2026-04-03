import XCTest

final class MenuBarProcessMetricsTests: XCTestCase {
    func testMenuBarProcessRowShowsCPUAndMemoryWithoutOnlineText() throws {
        let fileURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Sources/PM2GUI/Features/MenuBar/MenuBarExtraView.swift")

        let source = try String(contentsOf: fileURL, encoding: .utf8)

        XCTAssertTrue(source.contains("process.status == .online ? nil : process.status.title(language: l10n.language)"))
        XCTAssertTrue(source.contains("Text(metricDetail)"))
        XCTAssertTrue(source.contains("Text(uptimeDetail)"))
        XCTAssertTrue(source.contains("metricDetail"))
        XCTAssertTrue(source.contains("uptimeDetail"))
        XCTAssertTrue(source.contains(".frame(maxWidth: .infinity, alignment: .leading)"))
    }

    func testProcessSectionExpandsRowsToTrailingEdge() throws {
        let fileURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Sources/PM2GUI/Features/MenuBar/MenuBarExtraView.swift")

        let source = try String(contentsOf: fileURL, encoding: .utf8)

        XCTAssertTrue(source.contains("ProcessCompactRow("))
        XCTAssertTrue(source.contains(")\n                    .frame(maxWidth: .infinity, alignment: .leading)"))
    }
}
