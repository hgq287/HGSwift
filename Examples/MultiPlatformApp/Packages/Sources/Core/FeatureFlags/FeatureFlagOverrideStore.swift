import Foundation
import os

/// Stores local feature flag overrides (for example, from a Debug menu).
public protocol FeatureFlagOverrideStore: Sendable {
    func overrideValue(for flag: FeatureFlag) -> Bool?
    func setOverride(_ value: Bool?, for flag: FeatureFlag)
    func allOverrides() -> [String: Bool]
    func clearAll()
}

/// Thread-safe in-memory override store for tests and SwiftUI previews.
public final class InMemoryFeatureFlagOverrideStore: FeatureFlagOverrideStore {
    private let storage: OSAllocatedUnfairLock<[String: Bool]>

    public init(initialOverrides: [String: Bool] = [:]) {
        self.storage = OSAllocatedUnfairLock(initialState: initialOverrides)
    }

    public func overrideValue(for flag: FeatureFlag) -> Bool? {
        storage.withLock { $0[flag.key] }
    }

    public func setOverride(_ value: Bool?, for flag: FeatureFlag) {
        storage.withLock { state in
            if let value {
                state[flag.key] = value
            } else {
                state.removeValue(forKey: flag.key)
            }
        }
    }

    public func allOverrides() -> [String: Bool] {
        storage.withLock { $0 }
    }

    public func clearAll() {
        storage.withLock { $0.removeAll() }
    }
}

/// Persists local feature flag overrides in UserDefaults across app launches.
public final class UserDefaultsFeatureFlagOverrideStore: FeatureFlagOverrideStore, @unchecked Sendable {
    private let defaults: UserDefaults
    private let keyPrefix: String
    private let lock = OSAllocatedUnfairLock()

    public init(
        suiteName: String? = nil,
        keyPrefix: String = "hgswift.feature_flag_override."
    ) {
        self.defaults = suiteName.flatMap { UserDefaults(suiteName: $0) } ?? .standard
        self.keyPrefix = keyPrefix
    }

    public func overrideValue(for flag: FeatureFlag) -> Bool? {
        lock.withLock {
            let storageKey = keyPrefix + flag.key
            guard defaults.object(forKey: storageKey) != nil else { return nil }
            return defaults.bool(forKey: storageKey)
        }
    }

    public func setOverride(_ value: Bool?, for flag: FeatureFlag) {
        lock.withLock {
            let storageKey = keyPrefix + flag.key
            if let value {
                defaults.set(value, forKey: storageKey)
            } else {
                defaults.removeObject(forKey: storageKey)
            }
        }
    }

    public func allOverrides() -> [String: Bool] {
        lock.withLock {
            var result: [String: Bool] = [:]
            for (key, value) in defaults.dictionaryRepresentation() where key.hasPrefix(keyPrefix) {
                if let boolValue = value as? Bool {
                    let flagKey = String(key.dropFirst(keyPrefix.count))
                    result[flagKey] = boolValue
                }
            }
            return result
        }
    }

    public func clearAll() {
        lock.withLock {
            for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(keyPrefix) {
                defaults.removeObject(forKey: key)
            }
        }
    }
}
