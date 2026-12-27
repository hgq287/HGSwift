import Foundation

/// Provides read and write access to items, with optional local caching.
public protocol ItemRepository: Sendable {
    func fetchItems(forceRefresh: Bool) async throws -> [Item]
    func fetchItem(id: String) async throws -> Item
    func toggleFavorite(id: String) async throws -> Item
    func createItem(title: String, subtitle: String, category: String) async throws -> Item
}
