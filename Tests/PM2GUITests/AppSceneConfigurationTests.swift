import XCTest

final class AppSceneConfigurationTests: XCTestCase {
    func testMainSceneUsesSingleWindowInsteadOfWindowGroup() throws {
        let fileURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Sources/PM2GUI/App/PM2GUIApp.swift")

        let source = try String(contentsOf: fileURL, encoding: .utf8)

        XCTAssertTrue(source.contains("Window(\"PM2GUI\", id: Self.mainWindowID)"))
        XCTAssertFalse(source.contains("WindowGroup(id: Self.mainWindowID)"))
    }
}
