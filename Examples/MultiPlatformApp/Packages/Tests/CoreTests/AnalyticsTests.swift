import Foundation
import os
import Testing
@testable import Core

private final class SpyAnalyticsTracker: AnalyticsTracker {
    private let events = OSAllocatedUnfairLock<[AnalyticsEvent]>(initialState: [])

    func track(_ event: AnalyticsEvent) {
        events.withLock { $0.append(event) }
    }

    func recordedEvents() -> [AnalyticsEvent] {
        events.withLock { $0 }
    }
}

@Suite("Analytics")
struct AnalyticsTests {
    @Test("Privacy filter removes sensitive keys regardless of case")
    func privacyFilterStripsSensitiveKeys() {
        let filter = AnalyticsPrivacyFilter.default
        let raw = AnalyticsEvent(
            name: "auth_login_succeeded",
            properties: [
                "method": "sign_in",
                "screen": "login",
                "access_token": "secret-jwt",
                "password": "password123",
                "UserEmail": "demo@hgswift.dev",
                "api_key": "key-123",
                "authorization": "Bearer abc"
            ]
        )

        let sanitized = filter.sanitize(raw)
        #expect(sanitized.name == "auth_login_succeeded")
        #expect(sanitized.properties == ["method": "sign_in", "screen": "login"])
    }

    @Test("Composite tracker sanitizes once and forwards to all child trackers")
    func compositeTrackerForwardsSanitizedEvents() {
        let first = SpyAnalyticsTracker()
        let second = SpyAnalyticsTracker()
        let composite = CompositeAnalyticsTracker(trackers: [first, second])

        let event = AnalyticsEvent(
            name: "home_item_added",
            properties: [
                "category": "Work",
                "token": "should-not-leak"
            ]
        )

        composite.track(event)

        let expected = AnalyticsEvent(name: "home_item_added", properties: ["category": "Work"])
        #expect(first.recordedEvents() == [expected])
        #expect(second.recordedEvents() == [expected])
    }

    @Test("NoOp tracker accepts events without side effects")
    func noOpTrackerAcceptsEvents() {
        let tracker = NoOpAnalyticsTracker()
        tracker.track(.loginSucceeded(method: "sign_in"))
    }
}
