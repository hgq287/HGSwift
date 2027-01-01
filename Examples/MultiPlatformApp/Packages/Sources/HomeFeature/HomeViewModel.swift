import Foundation
import Observation
import Domain
import Core

/// Manages the Home screen item list, search filtering, and item actions.
@Observable
@MainActor
public final class HomeViewModel {
    public var items: [Item] = []
    public var searchText: String = ""
    public var isLoading: Bool = false
    public var errorMessage: String?

    public var filteredItems: [Item] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return items }
        return items.filter {
            $0.title.lowercased().contains(query)
                || $0.subtitle.lowercased().contains(query)
                || $0.category.lowercased().contains(query)
        }
    }

    private let fetchItemsUseCase: FetchItemsUseCase
    private let toggleFavoriteUseCase: ToggleFavoriteUseCase
    private let createItemUseCase: CreateItemUseCase
    private let logger: AppLogger
    private let analytics: any AnalyticsTracker

    public init(
        fetchItemsUseCase: FetchItemsUseCase,
        toggleFavoriteUseCase: ToggleFavoriteUseCase,
        createItemUseCase: CreateItemUseCase,
        logger: AppLogger = AppLogger(category: .ui),
        analytics: any AnalyticsTracker = NoOpAnalyticsTracker()
    ) {
        self.fetchItemsUseCase = fetchItemsUseCase
        self.toggleFavoriteUseCase = toggleFavoriteUseCase
        self.createItemUseCase = createItemUseCase
        self.logger = logger
        self.analytics = analytics
    }

    public func load(forceRefresh: Bool = false) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            items = try await fetchItemsUseCase.execute(forceRefresh: forceRefresh)
        } catch {
            errorMessage = error.localizedDescription
            logger.error("Failed to load items: \(error.localizedDescription)")
        }
    }

    public func toggleFavorite(for item: Item) async {
        do {
            let updated = try await toggleFavoriteUseCase.execute(id: item.id)
            if let index = items.firstIndex(where: { $0.id == updated.id }) {
                items[index] = updated
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func addItem(title: String, subtitle: String, category: String) async -> Bool {
        do {
            let created = try await createItemUseCase.execute(
                title: title,
                subtitle: subtitle,
                category: category
            )
            items.insert(created, at: 0)
            analytics.track(.itemAdded(category: created.category))
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
