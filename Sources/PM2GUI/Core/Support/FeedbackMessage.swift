import SwiftUI

struct FeedbackMessage: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case success
        case warning
        case error

        var autoDismissDelay: Duration? {
            switch self {
            case .success:
                return .seconds(3)
            case .warning, .error:
                return nil
            }
        }

        var iconName: String {
            switch self {
            case .success:
                return "checkmark.circle.fill"
            case .warning:
                return "exclamationmark.triangle.fill"
            case .error:
                return "xmark.octagon.fill"
            }
        }

        var tint: Color {
            switch self {
            case .success:
                return .green
            case .warning:
                return .orange
            case .error:
                return .red
            }
        }

        var background: Color {
            tint.opacity(0.12)
        }
    }

    let kind: Kind
    let title: String
    let message: String
}
