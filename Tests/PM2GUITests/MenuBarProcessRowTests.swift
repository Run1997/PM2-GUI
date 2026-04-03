import XCTest

final class MenuBarProcessRowTests: XCTestCase {
    func testProcessActionsMenuHidesSystemMenuIndicator() throws {
        let fileURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Sources/PM2GUI/Features/MenuBar/MenuBarExtraView.swift")

        let source = try String(contentsOf: fileURL, encoding: .utf8)

        XCTAssertTrue(source.contains(".menuIndicator(.hidden)"))
    }
}
