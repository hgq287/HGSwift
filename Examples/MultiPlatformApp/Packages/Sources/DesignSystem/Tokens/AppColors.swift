import SwiftUI

/// Semantic color palette that adapts to light and dark mode on iOS and macOS.
public enum AppColors {
    public static var background: Color {
        #if os(macOS)
        Color(nsColor: .windowBackgroundColor)
        #else
        Color(uiColor: .systemBackground)
        #endif
    }

    public static var secondaryBackground: Color {
        #if os(macOS)
        Color(nsColor: .controlBackgroundColor)
        #else
        Color(uiColor: .secondarySystemBackground)
        #endif
    }

    public static var primary: Color { .accentColor }
    public static var textPrimary: Color { .primary }
    public static var textSecondary: Color { .secondary }
    public static var error: Color { .red }
    public static var success: Color { .green }
}
