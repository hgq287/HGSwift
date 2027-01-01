import Foundation

/// Protocol for tracking app events without coupling features to a vendor SDK.
public protocol AnalyticsTracker: Sendable {
    func track(_ event: AnalyticsEvent)
}

/// Discards all events. Useful for previews, unit tests, or opt-out states.
public struct NoOpAnalyticsTracker: AnalyticsTracker {
    public init() {}

    public func track(_ event: AnalyticsEvent) {}
}

/// Logs sanitized events to Apple's unified logging system.
public struct ConsoleAnalyticsTracker: AnalyticsTracker {
    private let logger: AppLogger
    private let privacyFilter: AnalyticsPrivacyFilter

    public init(
        logger: AppLogger = AppLogger(category: .analytics),
        privacyFilter: AnalyticsPrivacyFilter = .default
    ) {
        self.logger = logger
        self.privacyFilter = privacyFilter
    }

    public func track(_ event: AnalyticsEvent) {
        let cleanEvent = privacyFilter.sanitize(event)
        if cleanEvent.properties.isEmpty {
            logger.info("[Analytics] \(cleanEvent.name)")
        } else {
            let formatted = cleanEvent.properties
                .sorted { $0.key < $1.key }
                .map { "\($0.key)=\($0.value)" }
                .joined(separator: ", ")
            logger.info("[Analytics] \(cleanEvent.name) (\(formatted))")
        }
    }
}

/// Filters events once for privacy and forwards them to multiple backends.
public struct CompositeAnalyticsTracker: AnalyticsTracker {
    private let trackers: [any AnalyticsTracker]
    private let privacyFilter: AnalyticsPrivacyFilter

    public init(
        trackers: [any AnalyticsTracker],
        privacyFilter: AnalyticsPrivacyFilter = .default
    ) {
        self.trackers = trackers
        self.privacyFilter = privacyFilter
    }

    public func track(_ event: AnalyticsEvent) {
        let cleanEvent = privacyFilter.sanitize(event)
        for tracker in trackers {
            tracker.track(cleanEvent)
        }
    }
}
