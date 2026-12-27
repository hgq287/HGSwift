import SwiftUI

/// Labeled text or password input field with consistent styling.
public struct AppTextField: View {
    private let label: String
    private let placeholder: String
    @Binding private var text: String
    private let isSecure: Bool

    public init(
        label: String,
        placeholder: String = "",
        text: Binding<String>,
        isSecure: Bool = false
    ) {
        self.label = label
        self.placeholder = placeholder.isEmpty ? label : placeholder
        self._text = text
        self.isSecure = isSecure
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xxs) {
            Text(label)
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)

            Group {
                if isSecure {
                    SecureField(placeholder, text: $text)
                } else {
                    TextField(placeholder, text: $text)
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        #endif
                }
            }
            .textFieldStyle(.roundedBorder)
        }
    }
}
