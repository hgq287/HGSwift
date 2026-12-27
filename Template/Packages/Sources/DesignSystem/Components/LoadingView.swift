import SwiftUI

/// Centered loading indicator with an optional status message.
public struct LoadingView: View {
    private let message: String

    public init(_ message: String = "Loading...") {
        self.message = message
    }

    public var body: some View {
        VStack(spacing: AppSpacing.sm) {
            ProgressView()
            Text(message)
                .font(AppTypography.callout)
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
