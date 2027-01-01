import Foundation

/// A typed analytics event with a name and string properties.
public struct AnalyticsEvent: Equatable, Sendable {
    public let name: String
    public let properties: [String: String]

    public init(name: String, properties: [String: String] = [:]) {
        self.name = name
        self.properties = properties
    }
}

public extension AnalyticsEvent {
    static func loginSucceeded(method: String) -> AnalyticsEvent {
        AnalyticsEvent(
            name: "auth_login_succeeded",
            properties: ["method": method]
        )
    }

    static func loginFailed(method: String, reason: String) -> AnalyticsEvent {
        AnalyticsEvent(
            name: "auth_login_failed",
            properties: [
                "method": method,
                "reason": reason
            ]
        )
    }

    static func itemAdded(category: String) -> AnalyticsEvent {
        AnalyticsEvent(
            name: "home_item_added",
            properties: ["category": category]
        )
    }
}
