import Foundation
import Domain

public struct ItemDTO: Decodable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let category: String
    public let isFavorite: Bool
    public let updatedAt: Date?

    public init(
        id: String,
        title: String,
        subtitle: String,
        category: String,
        isFavorite: Bool,
        updatedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.category = category
        self.isFavorite = isFavorite
        self.updatedAt = updatedAt
    }

    public func toDomain() -> Item {
        Item(
            id: id,
            title: title,
            subtitle: subtitle,
            category: category,
            isFavorite: isFavorite,
            updatedAt: updatedAt ?? Date()
        )
    }
}

public struct ItemsResponseDTO: Decodable, Sendable {
    public let items: [ItemDTO]
    public let page: Int?
    public let perPage: Int?
    public let total: Int?
    public let totalPages: Int?

    public init(
        items: [ItemDTO],
        page: Int? = nil,
        perPage: Int? = nil,
        total: Int? = nil,
        totalPages: Int? = nil
    ) {
        self.items = items
        self.page = page
        self.perPage = perPage
        self.total = total
        self.totalPages = totalPages
    }
}

public struct CreateItemRequestDTO: Encodable, Sendable {
    public let title: String
    public let subtitle: String
    public let category: String

    public init(title: String, subtitle: String, category: String) {
        self.title = title
        self.subtitle = subtitle
        self.category = category
    }
}
