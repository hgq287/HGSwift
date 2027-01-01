import Foundation
import Testing
@testable import Core

@Suite("Feature Flags")
struct FeatureFlagsTests {
    private let sampleFlag = FeatureFlag(
        key: "sample_flag",
        defaultValue: false,
        description: "Test flag"
    )

    @Test("Falls back to built-in default when no remote or override is set")
    @MainActor
    func defaultValueFallback() {
        let store = FeatureFlagStore()
        #expect(store.isEnabled(sampleFlag) == false)
        #expect(store.source(for: sampleFlag) == .default)
        #expect(store.isEnabled(.showItemCategories) == true)
    }

    @Test("Remote provider overrides built-in default")
    @MainActor
    func remoteOverridesDefault() {
        let remote = StaticFeatureFlagProvider(values: [sampleFlag.key: true])
        let store = FeatureFlagStore(remoteProvider: remote)

        #expect(store.isEnabled(sampleFlag) == true)
        #expect(store.source(for: sampleFlag) == .remote)
    }

    @Test("Local override beats remote provider and default")
    @MainActor
    func localOverridePrecedence() {
        let remote = StaticFeatureFlagProvider(values: [sampleFlag.key: true])
        let overrides = InMemoryFeatureFlagOverrideStore()
        let store = FeatureFlagStore(remoteProvider: remote, overrideStore: overrides)

        store.setOverride(false, for: sampleFlag)
        #expect(store.isEnabled(sampleFlag) == false)
        #expect(store.source(for: sampleFlag) == .override)
        #expect(store.overrideValue(for: sampleFlag) == false)

        // Removing the override falls back to the remote provider.
        store.setOverride(nil, for: sampleFlag)
        #expect(store.isEnabled(sampleFlag) == true)
        #expect(store.source(for: sampleFlag) == .remote)
    }

    @Test("Clear all overrides resets every overridden flag")
    @MainActor
    func clearAllOverrides() {
        let overrides = InMemoryFeatureFlagOverrideStore()
        let store = FeatureFlagStore(overrideStore: overrides)

        store.setOverride(true, for: sampleFlag)
        store.setOverride(false, for: .showItemCategories)
        #expect(store.isEnabled(sampleFlag) == true)
        #expect(store.isEnabled(.showItemCategories) == false)

        store.clearAllOverrides()
        #expect(store.isEnabled(sampleFlag) == false)
        #expect(store.isEnabled(.showItemCategories) == true)
        #expect(overrides.allOverrides().isEmpty)
    }

    @Test("UserDefaults override store persists and clears values")
    func userDefaultsPersistence() {
        let suiteName = "hgswift.tests.flags.\(UUID().uuidString)"
        let store = UserDefaultsFeatureFlagOverrideStore(suiteName: suiteName)
        defer {
            store.clearAll()
            UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName)
        }

        #expect(store.overrideValue(for: sampleFlag) == nil)
        store.setOverride(true, for: sampleFlag)
        #expect(store.overrideValue(for: sampleFlag) == true)
        #expect(store.allOverrides()[sampleFlag.key] == true)

        // Re-opening the same suite reads the saved value.
        let reloaded = UserDefaultsFeatureFlagOverrideStore(suiteName: suiteName)
        #expect(reloaded.overrideValue(for: sampleFlag) == true)

        reloaded.clearAll()
        #expect(reloaded.overrideValue(for: sampleFlag) == nil)
    }
}
