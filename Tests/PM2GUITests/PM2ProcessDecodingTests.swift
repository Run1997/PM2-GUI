import XCTest
@testable import PM2GUI

final class PM2ProcessDecodingTests: XCTestCase {
    func testDecodesProcessListFromPM2JList() throws {
        let json = """
        [
          {
            "pm_id": 7,
            "name": "api",
            "monit": {
              "cpu": 4,
              "memory": 73400320
            },
            "pm2_env": {
              "status": "online",
              "restart_time": 2,
              "pm_uptime": 1711957000000,
              "pm_exec_path": "/Users/run/project/server.js",
              "pm_cwd": "/Users/run/project",
              "instances": 1,
              "exec_mode": "fork",
              "watch": false
            }
          }
        ]
        """

        let decoded = try JSONDecoder().decode([PM2Process].self, from: Data(json.utf8))

        XCTAssertEqual(decoded.count, 1)
        XCTAssertEqual(decoded[0].name, "api")
        XCTAssertEqual(decoded[0].status, .online)
        XCTAssertEqual(decoded[0].restartCount, 2)
        XCTAssertEqual(decoded[0].memoryBytes, 73_400_320)
        XCTAssertEqual(decoded[0].commandTarget, "7")
    }
}
