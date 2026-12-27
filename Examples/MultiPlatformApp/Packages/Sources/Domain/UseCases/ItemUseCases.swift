import Foundation

/// Loads items for the home screen.
public struct FetchItemsUseCase: Sendable {
    private let repository: any ItemRepository

    public init(repository: any ItemRepository) {
        self.repository = repository
    }

    public func execute(forceRefresh: Bool = false) async throws -> [Item] {
        try await repository.fetchItems(forceRefresh: forceRefresh)
    }
}

/// Toggles the favorite state of an item.
public struct ToggleFavoriteUseCase: Sendable {
    private let repository: any ItemRepository

    public init(repository: any ItemRepository) {
        self.repository = repository
    }

    public func execute(id: String) async throws -> Item {
        try await repository.toggleFavorite(id: id)
    }
}

/// Creates a new item after basic validation.
public struct CreateItemUseCase: Sendable {
    private let repository: any ItemRepository

    public init(repository: any ItemRepository) {
        self.repository = repository
    }

    public func execute(title: String, subtitle: String, category: String) async throws -> Item {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            throw AppError.invalidInput("Title cannot be empty.")
        }

        let trimmedSubtitle = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCategory = category.trimmingCharacters(in: .whitespacesAndNewlines)
        return try await repository.createItem(
            title: trimmedTitle,
            subtitle: trimmedSubtitle,
            category: trimmedCategory.isEmpty ? "General" : trimmedCategory
        )
    }
}
