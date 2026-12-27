import Foundation
import Domain

/// Stateful mock item repository with optional local SQLite caching.
public actor MockItemRepository: ItemRepository {
    private let database: (any DatabaseManaging)?
    private var items: [Item]

    public init(database: (any DatabaseManaging)? = nil) {
        self.database = database
        self.items = [
            Item(
                id: "item-1",
                title: "Clean Architecture Modules",
                subtitle: "Domain, Core, Data, DesignSystem, and Features split into local Swift packages.",
                category: "Architecture",
                isFavorite: true
            ),
            Item(
                id: "item-2",
                title: "Cross-Platform SwiftUI",
                subtitle: "One shared UI and navigation layer powering both iOS and macOS apps.",
                category: "UI",
                isFavorite: false
            ),
            Item(
                id: "item-3",
                title: "GRDB Local Cache",
                subtitle: "Actor-isolated SQLite database with versioned migrations and in-memory tests.",
                category: "Storage",
                isFavorite: false
            )
        ]
    }

    public func fetchItems(forceRefresh: Bool) async throws -> [Item] {
        if let database {
            let cached = try await database.fetchItems()
            if !cached.isEmpty && !forceRefresh {
                items = cached
                return cached
            }
            try await database.saveItems(items)
        }
        return items
    }

    public func fetchItem(id: String) async throws -> Item {
        guard let item = items.first(where: { $0.id == id }) else {
            throw AppError.notFound
        }
        return item
    }

    public func toggleFavorite(id: String) async throws -> Item {
        guard let index = items.firstIndex(where: { $0.id == id }) else {
            throw AppError.notFound
        }
        items[index].isFavorite.toggle()
        let updated = items[index]
        if let database {
            try await database.saveItem(updated)
        }
        return updated
    }

    public func createItem(title: String, subtitle: String, category: String) async throws -> Item {
        let newItem = Item(
            id: "item-\(UUID().uuidString.prefix(8))",
            title: title,
            subtitle: subtitle,
            category: category,
            isFavorite: false,
            updatedAt: Date()
        )
        items.insert(newItem, at: 0)
        if let database {
            try await database.saveItem(newItem)
        }
        return newItem
    }
}
