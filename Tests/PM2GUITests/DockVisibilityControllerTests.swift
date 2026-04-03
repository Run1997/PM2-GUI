import XCTest

final class DockVisibilityControllerTests: XCTestCase {
    func testContentViewSyncsDockVisibilityWithMainWindowLifecycle() throws {
        let fileURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Sources/PM2GUI/App/ContentView.swift")

        let source = try String(contentsOf: fileURL, encoding: .utf8)

        XCTAssertTrue(source.contains("DockVisibilityController.mainWindowDidAppear()"))
        XCTAssertTrue(source.contains("DockVisibilityController.mainWindowDidDisappear()"))
    }
}
