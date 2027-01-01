import Foundation

/// Supplies flag values from a remote config service or static configuration.
/// Return nil when this provider has no value for a flag.
public protocol FeatureFlagProvider: Sendable {
    func boolValue(for flag: FeatureFlag) -> Bool?
}

/// Dictionary-backed provider useful for remote snapshots, previews, and tests.
public struct StaticFeatureFlagProvider: FeatureFlagProvider {
    private let values: [String: Bool]

    public init(values: [String: Bool] = [:]) {
        self.values = values
    }

    public func boolValue(for flag: FeatureFlag) -> Bool? {
        values[flag.key]
    }
}
