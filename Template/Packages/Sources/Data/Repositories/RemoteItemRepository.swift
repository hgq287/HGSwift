import Foundation
import Domain
import Core

/// Loads items from the remote API and caches them locally in SQLite.
public struct RemoteItemRepository: ItemRepository {
    private let httpClient: any HTTPClient
    private let database: any DatabaseManaging

    public init(httpClient: any HTTPClient, database: any DatabaseManaging) {
        self.httpClient = httpClient
        self.database = database
    }

    public func fetchItems(forceRefresh: Bool) async throws -> [Item] {
        if !forceRefresh {
            let cached = try await database.fetchItems()
            if !cached.isEmpty {
                return cached
            }
        }

        let endpoint = Endpoint(path: "/items", method: .get)
        let response = try await httpClient.send(endpoint, as: ItemsResponseDTO.self)
        let items = response.items.map { $0.toDomain() }
        try await database.saveItems(items)
        return items
    }

    public func fetchItem(id: String) async throws -> Item {
        if let cached = try await database.fetchItem(id: id) {
            return cached
        }
        let endpoint = Endpoint(path: "/items/\(id)", method: .get)
        let dto = try await httpClient.send(endpoint, as: ItemDTO.self)
        let item = dto.toDomain()
        try await database.saveItem(item)
        return item
    }

    public func toggleFavorite(id: String) async throws -> Item {
        let endpoint = Endpoint(path: "/items/\(id)/favorite", method: .post)
        let dto = try await httpClient.send(endpoint, as: ItemDTO.self)
        let updated = dto.toDomain()
        try await database.saveItem(updated)
        return updated
    }

    public func createItem(title: String, subtitle: String, category: String) async throws -> Item {
        let body = try Endpoint.jsonBody(CreateItemRequestDTO(title: title, subtitle: subtitle, category: category))
        let endpoint = Endpoint(path: "/items", method: .post, body: body)
        let dto = try await httpClient.send(endpoint, as: ItemDTO.self)
        let created = dto.toDomain()
        try await database.saveItem(created)
        return created
    }
}
