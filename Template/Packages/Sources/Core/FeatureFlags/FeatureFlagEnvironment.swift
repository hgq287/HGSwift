import SwiftUI

private struct FeatureFlagStoreKey: EnvironmentKey {
    static let defaultValue: FeatureFlagStore? = nil
}

public extension EnvironmentValues {
    var featureFlags: FeatureFlagStore? {
        get { self[FeatureFlagStoreKey.self] }
        set { self[FeatureFlagStoreKey.self] = newValue }
    }
}
