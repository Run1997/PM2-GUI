import Foundation

struct StartRequest: Equatable, Sendable {
    var name: String
    var scriptPath: String
    var workingDirectory: String
    var argumentsText: String
    var interpreter: String
    var instances: Int
    var watch: Bool

    static let empty = StartRequest(
        name: "",
        scriptPath: "",
        workingDirectory: "",
        argumentsText: "",
        interpreter: "",
        instances: 1,
        watch: false
    )

    var trimmedName: String? {
        name.trimmedNonEmpty
    }

    var trimmedScriptPath: String? {
        scriptPath.trimmedNonEmpty
    }

    var trimmedWorkingDirectory: String? {
        workingDirectory.trimmedNonEmpty
    }

    var trimmedInterpreter: String? {
        interpreter.trimmedNonEmpty
    }
}
