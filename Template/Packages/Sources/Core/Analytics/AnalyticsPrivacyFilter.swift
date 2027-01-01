import Foundation

/// Strips sensitive property keys before events leave the app.
public struct AnalyticsPrivacyFilter: Sendable {
    public static let defaultBlockedKeywords: Set<String> = [
        "token",
        "password",
        "passwd",
        "secret",
        "email",
        "authorization",
        "api_key",
        "apikey",
        "credential",
        "ssn",
        "credit_card",
        "phone"
    ]

    public static let `default` = AnalyticsPrivacyFilter()

    private let blockedKeywords: Set<String>

    public init(blockedKeywords: Set<String> = AnalyticsPrivacyFilter.defaultBlockedKeywords) {
        self.blockedKeywords = Set(blockedKeywords.map { $0.lowercased() })
    }

    /// Returns a copy of the event with sensitive properties removed.
    public func sanitize(_ event: AnalyticsEvent) -> AnalyticsEvent {
        let filtered = event.properties.filter { key, _ in
            let lowered = key.lowercased()
            return !blockedKeywords.contains { lowered.contains($0) }
        }
        return AnalyticsEvent(name: event.name, properties: filtered)
    }
}
