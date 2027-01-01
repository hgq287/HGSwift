import SwiftUI
import Domain
import Core
import DesignSystem

/// Displays a searchable list of items with add and favorite actions.
public struct HomeView: View {
    @Environment(\.featureFlags) private var featureFlags
    @Bindable private var viewModel: HomeViewModel
    private let user: User
    private let onSelectItem: (Item) -> Void
    @State private var isShowingAddSheet = false
    @State private var newTitle = ""
    @State private var newSubtitle = ""
    @State private var newCategory = "General"

    public init(
        viewModel: HomeViewModel,
        user: User,
        onSelectItem: @escaping (Item) -> Void
    ) {
        self.viewModel = viewModel
        self.user = user
        self.onSelectItem = onSelectItem
    }

    private var showsCategories: Bool {
        featureFlags?.isEnabled(.showItemCategories) ?? FeatureFlag.showItemCategories.defaultValue
    }

    public var body: some View {
        Group {
            if viewModel.isLoading && viewModel.items.isEmpty {
                LoadingView("Loading items...")
            } else if viewModel.filteredItems.isEmpty {
                EmptyStateView(
                    systemImage: "tray",
                    title: "No Items Yet",
                    message: "Add your first item to see how the Clean Architecture flow works.",
                    actionTitle: "Add Item"
                ) {
                    isShowingAddSheet = true
                }
            } else {
                List {
                    if let errorMessage = viewModel.errorMessage {
                        ErrorBanner(errorMessage) {
                            viewModel.errorMessage = nil
                        }
                        .listRowSeparator(.hidden)
                    }

                    Section("Welcome back, \(user.displayName)") {
                        ForEach(viewModel.filteredItems) { item in
                            Button {
                                onSelectItem(item)
                            } label: {
                                HStack(spacing: AppSpacing.sm) {
                                    VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                                        Text(item.title)
                                            .font(AppTypography.headline)
                                            .foregroundStyle(AppColors.textPrimary)

                                        Text(item.subtitle)
                                            .font(AppTypography.callout)
                                            .foregroundStyle(AppColors.textSecondary)
                                            .lineLimit(2)

                                        if showsCategories && !item.category.isEmpty {
                                            Text(item.category)
                                                .font(AppTypography.caption)
                                                .foregroundStyle(AppColors.primary)
                                        }
                                    }

                                    Spacer()

                                    Button {
                                        Task { await viewModel.toggleFavorite(for: item) }
                                    } label: {
                                        Image(systemName: item.isFavorite ? "star.fill" : "star")
                                            .foregroundStyle(item.isFavorite ? .yellow : AppColors.textSecondary)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.vertical, AppSpacing.xxs)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .refreshable {
                    await viewModel.load(forceRefresh: true)
                }
            }
        }
        .navigationTitle("Home")
        .searchable(text: $viewModel.searchText, prompt: "Search items")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    isShowingAddSheet = true
                } label: {
                    Label("Add Item", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isShowingAddSheet) {
            addItemSheet
        }
        .task {
            if viewModel.items.isEmpty {
                await viewModel.load()
            }
        }
    }

    private var addItemSheet: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $newTitle)
                TextField("Description", text: $newSubtitle)
                TextField("Category", text: $newCategory)
            }
            .navigationTitle("New Item")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isShowingAddSheet = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            let saved = await viewModel.addItem(
                                title: newTitle,
                                subtitle: newSubtitle,
                                category: newCategory
                            )
                            if saved {
                                newTitle = ""
                                newSubtitle = ""
                                newCategory = "General"
                                isShowingAddSheet = false
                            }
                        }
                    }
                    .disabled(newTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 360, minHeight: 240)
        #endif
    }
}

#Preview {
    let repo = PreviewItemRepository()
    let vm = HomeViewModel(
        fetchItemsUseCase: FetchItemsUseCase(repository: repo),
        toggleFavoriteUseCase: ToggleFavoriteUseCase(repository: repo),
        createItemUseCase: CreateItemUseCase(repository: repo)
    )
    NavigationStack {
        HomeView(
            viewModel: vm,
            user: User(id: "1", username: "demo", email: "demo@example.com", displayName: "Demo User"),
            onSelectItem: { _ in }
        )
    }
    .environment(\.featureFlags, FeatureFlagStore())
}

private actor PreviewItemRepository: ItemRepository {
    private var items = [
        Item(id: "1", title: "Preview Item", subtitle: "Works in Xcode Previews without live data.", category: "Demo", isFavorite: true)
    ]
    func fetchItems(forceRefresh: Bool) async throws -> [Item] { items }
    func fetchItem(id: String) async throws -> Item { items[0] }
    func toggleFavorite(id: String) async throws -> Item { items[0] }
    func createItem(title: String, subtitle: String, category: String) async throws -> Item {
        Item(id: UUID().uuidString, title: title, subtitle: subtitle, category: category)
    }
}
