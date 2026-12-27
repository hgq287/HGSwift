import SwiftUI
import Domain
import DesignSystem

/// Shows full details for a single item.
public struct ItemDetailView: View {
    private let item: Item
    private let onToggleFavorite: () -> Void

    public init(item: Item, onToggleFavorite: @escaping () -> Void) {
        self.item = item
        self.onToggleFavorite = onToggleFavorite
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    Text(item.category.uppercased())
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.primary)
                        .padding(.horizontal, AppSpacing.xs)
                        .padding(.vertical, AppSpacing.xxs)
                        .background(AppColors.primary.opacity(0.12))
                        .clipShape(Capsule())

                    Spacer()

                    Button(action: onToggleFavorite) {
                        Label(
                            item.isFavorite ? "Favorited" : "Favorite",
                            systemImage: item.isFavorite ? "star.fill" : "star"
                        )
                    }
                    .buttonStyle(.bordered)
                }

                Text(item.title)
                    .font(AppTypography.largeTitle)

                Text(item.subtitle)
                    .font(AppTypography.body)
                    .foregroundStyle(AppColors.textSecondary)

                Divider()

                Text("Updated \(item.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
            .padding(AppSpacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Details")
    }
}

#Preview {
    NavigationStack {
        ItemDetailView(
            item: Item(
                id: "preview-1",
                title: "Clean Architecture",
                subtitle: "Keep business logic isolated from UI and storage.",
                category: "Architecture",
                isFavorite: true
            ),
            onToggleFavorite: {}
        )
    }
}
