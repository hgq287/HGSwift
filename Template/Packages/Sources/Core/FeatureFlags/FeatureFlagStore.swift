import Foundation
import Observation

/// Shows which layer supplied a feature flag's active value.
public enum FeatureFlagSource: Equatable, Sendable {
    case override
    case remote
    case `default`
}

/// Layered feature flag store: local overrides > remote provider > built-in defaults.
@Observable
@MainActor
public final class FeatureFlagStore {
    private var remoteProvider: any FeatureFlagProvider
    private let overrideStore: any FeatureFlagOverrideStore
    private var revision: Int = 0

    public init(
        remoteProvider: any FeatureFlagProvider = StaticFeatureFlagProvider(),
        overrideStore: any FeatureFlagOverrideStore = InMemoryFeatureFlagOverrideStore()
    ) {
        self.remoteProvider = remoteProvider
        self.overrideStore = overrideStore
    }

    /// Returns the active boolean value for a flag using layer precedence.
    public func isEnabled(_ flag: FeatureFlag) -> Bool {
        _ = revision
        if let localOverride = overrideStore.overrideValue(for: flag) {
            return localOverride
        }
        if let remoteValue = remoteProvider.boolValue(for: flag) {
            return remoteValue
        }
        return flag.defaultValue
    }

    /// Reports which layer currently decides the flag's value.
    public func source(for flag: FeatureFlag) -> FeatureFlagSource {
        _ = revision
        if overrideStore.overrideValue(for: flag) != nil {
            return .override
        }
        if remoteProvider.boolValue(for: flag) != nil {
            return .remote
        }
        return .default
    }

    public func overrideValue(for flag: FeatureFlag) -> Bool? {
        _ = revision
        return overrideStore.overrideValue(for: flag)
    }

    public func setOverride(_ value: Bool?, for flag: FeatureFlag) {
        overrideStore.setOverride(value, for: flag)
        revision += 1
    }

    public func clearAllOverrides() {
        overrideStore.clearAll()
        revision += 1
    }

    public func updateRemoteProvider(_ provider: any FeatureFlagProvider) {
        remoteProvider = provider
        revision += 1
    }
}
