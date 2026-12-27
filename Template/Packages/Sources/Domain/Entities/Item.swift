import Foundation

/// Sample domain entity used to show the full list, detail, and local cache flow.
public struct Item: Identifiable, Equatable, Hashable, Sendable, Codable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let category: String
    public var isFavorite: Bool
    public let updatedAt: Date

    public init(
        id: String,
        title: String,
        subtitle: String,
        category: String,
        isFavorite: Bool = false,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.category = category
        self.isFavorite = isFavorite
        self.updatedAt = updatedAt
    }
}
