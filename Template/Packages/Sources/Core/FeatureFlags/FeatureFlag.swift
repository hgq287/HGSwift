import Foundation

/// A typed boolean feature flag with a built-in default value.
public struct FeatureFlag: Hashable, Sendable {
    public let key: String
    public let defaultValue: Bool
    public let description: String

    public init(key: String, defaultValue: Bool, description: String = "") {
        self.key = key
        self.defaultValue = defaultValue
        self.description = description
    }
}

public extension FeatureFlag {
    /// Shows category labels on items in the Home list.
    static let showItemCategories = FeatureFlag(
        key: "show_item_categories",
        defaultValue: true,
        description: "Show category tags on items in the Home list."
    )

    /// Built-in flags listed for inspection or a future Debug menu.
    static let allFlags: [FeatureFlag] = [
        .showItemCategories
    ]
}
