import XCTest
@testable import PM2GUI

final class StartRequestCommandTests: XCTestCase {
    func testBuildStartArgumentsIncludesCommonFields() throws {
        let repository = PM2Repository()
        let request = StartRequest(
            name: "api",
            scriptPath: "/Users/run/project/server.js",
            workingDirectory: "/Users/run/project",
            argumentsText: "--port 3000 --label \"worker a\"",
            interpreter: "",
            instances: 2,
            watch: true
        )

        let arguments = try repository.buildStartArguments(from: request)

        XCTAssertEqual(arguments, [
            "start",
            "/Users/run/project/server.js",
            "--name", "api",
            "--cwd", "/Users/run/project",
            "--instances", "2",
            "--watch",
            "--",
            "--port", "3000", "--label", "worker a"
        ])
    }

    func testBuildStartArgumentsIncludesInterpreterWhenProvided() throws {
        let repository = PM2Repository()
        let request = StartRequest(
            name: "gitnexus-mcp",
            scriptPath: "/opt/homebrew/bin/gitnexus",
            workingDirectory: "/Users/run/project",
            argumentsText: "mcp",
            interpreter: "none",
            instances: 1,
            watch: false
        )

        let arguments = try repository.buildStartArguments(from: request)

        XCTAssertEqual(arguments, [
            "start",
            "/opt/homebrew/bin/gitnexus",
            "--name", "gitnexus-mcp",
            "--interpreter", "none",
            "--cwd", "/Users/run/project",
            "--",
            "mcp"
        ])
    }

    func testBuildStartArgumentsOmitsInterpreterWhenBlank() throws {
        let repository = PM2Repository()
        let request = StartRequest(
            name: "api",
            scriptPath: "/Users/run/project/server.js",
            workingDirectory: "/Users/run/project",
            argumentsText: "",
            interpreter: "   ",
            instances: 1,
            watch: false
        )

        let arguments = try repository.buildStartArguments(from: request)

        XCTAssertFalse(arguments.contains("--interpreter"))
    }

    func testArgumentParserHandlesQuotesAndWhitespace() {
        let parsed = CommandArgumentParser.parse("  --env dev   --label 'worker a'  \"quoted value\" ")

        XCTAssertEqual(parsed, ["--env", "dev", "--label", "worker a", "quoted value"])
    }
}
