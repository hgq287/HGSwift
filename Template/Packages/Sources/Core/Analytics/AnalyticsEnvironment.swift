import SwiftUI

private struct AnalyticsTrackerKey: EnvironmentKey {
    static let defaultValue: any AnalyticsTracker = NoOpAnalyticsTracker()
}

public extension EnvironmentValues {
    var analytics: any AnalyticsTracker {
        get { self[AnalyticsTrackerKey.self] }
        set { self[AnalyticsTrackerKey.self] = newValue }
    }
}
