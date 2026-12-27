import Foundation

/// Runtime environment for the app.
public enum AppEnvironment: String, CaseIterable, Sendable, Codable {
    case mock
    case dev
    case staging
    case prod

    public var displayName: String {
        switch self {
        case .mock: return "Mock"
        case .dev: return "Development"
        case .staging: return "Staging"
        case .prod: return "Production"
        }
    }

    public var usesMockData: Bool {
        self == .mock
    }
}
