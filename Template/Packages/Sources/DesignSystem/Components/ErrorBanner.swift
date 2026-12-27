import SwiftUI

/// Inline banner for showing recoverable errors to the user.
public struct ErrorBanner: View {
    private let message: String
    private let onDismiss: (() -> Void)?

    public init(_ message: String, onDismiss: (() -> Void)? = nil) {
        self.message = message
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: AppSpacing.xs) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(AppColors.error)

            Text(message)
                .font(AppTypography.callout)
                .foregroundStyle(AppColors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)

            if let onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppColors.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(AppSpacing.sm)
        .background(AppColors.error.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.sm))
    }
}
