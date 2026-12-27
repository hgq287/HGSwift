import SwiftUI
import Domain
import Core
import DesignSystem

/// Displays account details, active environment config, and sign-out action.
public struct SettingsView: View {
    private let user: User
    private let config: AppConfig
    private let onLogout: () -> Void

    public init(user: User, config: AppConfig, onLogout: @escaping () -> Void) {
        self.user = user
        self.config = config
        self.onLogout = onLogout
    }

    public var body: some View {
        Form {
            Section("Account") {
                LabeledContent("Name", value: user.displayName)
                LabeledContent("Username", value: user.username)
                LabeledContent("Email", value: user.email)
            }

            Section("Environment") {
                LabeledContent("Mode", value: config.environment.displayName)
                LabeledContent("API Base URL", value: config.apiBaseURL.absoluteString)
                LabeledContent("API Version", value: config.apiNamespace)
                LabeledContent("App Version", value: "\(config.appVersion) (\(config.buildNumber))")
            }

            Section {
                Button("Sign Out", role: .destructive, action: onLogout)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Settings")
    }
}

#Preview {
    NavigationStack {
        SettingsView(
            user: User(id: "1", username: "demo", email: "demo@example.com", displayName: "Demo User"),
            config: AppConfig(),
            onLogout: {}
        )
    }
}
