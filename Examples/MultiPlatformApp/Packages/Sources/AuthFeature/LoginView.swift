import SwiftUI
import Domain
import DesignSystem

/// Cross-platform Sign In and Sign Up screen.
public struct LoginView: View {
    @Bindable private var viewModel: LoginViewModel
    private let appName: String

    public init(viewModel: LoginViewModel, appName: String = "MultiPlatformApp") {
        self.viewModel = viewModel
        self.appName = appName
    }

    public var body: some View {
        VStack(spacing: AppSpacing.lg) {
            VStack(spacing: AppSpacing.xs) {
                Image(systemName: "swift")
                    .font(.system(size: 44))
                    .foregroundStyle(AppColors.primary)

                Text(appName)
                    .font(AppTypography.largeTitle)

                Text("Sign in to continue")
                    .font(AppTypography.callout)
                    .foregroundStyle(AppColors.textSecondary)
            }

            Picker("Mode", selection: $viewModel.mode) {
                ForEach(LoginViewModel.Mode.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            VStack(spacing: AppSpacing.md) {
                AppTextField(label: "Username", text: $viewModel.username)

                if viewModel.mode == .signUp {
                    AppTextField(label: "Email", placeholder: "you@example.com", text: $viewModel.email)
                }

                AppTextField(label: "Password", text: $viewModel.password, isSecure: true)
            }

            if let errorMessage = viewModel.errorMessage {
                ErrorBanner(errorMessage) {
                    viewModel.errorMessage = nil
                }
            }

            PrimaryButton(viewModel.mode.rawValue, isLoading: viewModel.isLoading) {
                Task {
                    await viewModel.submit()
                }
            }

            if viewModel.mode == .signIn {
                Text("Demo account: demo / password123")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
        .padding(AppSpacing.lg)
        .frame(maxWidth: 420)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.background)
    }
}

#Preview {
    let previewAuthRepo = PreviewAuthRepository()
    let previewTokens = PreviewTokenStore()
    let viewModel = LoginViewModel(
        loginUseCase: LoginUseCase(authRepository: previewAuthRepo, tokenStore: previewTokens),
        registerUseCase: RegisterUseCase(authRepository: previewAuthRepo, tokenStore: previewTokens),
        onAuthenticated: { _ in }
    )
    LoginView(viewModel: viewModel)
}

private struct PreviewAuthRepository: AuthRepository {
    func login(username: String, password: String) async throws -> AuthSession {
        AuthSession(
            user: User(id: "1", username: username, email: "demo@example.com", displayName: "Demo"),
            tokens: AuthTokens(accessToken: "a", refreshToken: "r", expiresAt: Date().addingTimeInterval(3600))
        )
    }
    func register(username: String, email: String, password: String) async throws -> AuthSession {
        try await login(username: username, password: password)
    }
    func refreshToken(_ refreshToken: String) async throws -> AuthTokens {
        AuthTokens(accessToken: "a", refreshToken: "r", expiresAt: Date().addingTimeInterval(3600))
    }
    func currentUser(accessToken: String) async throws -> User {
        User(id: "1", username: "demo", email: "demo@example.com", displayName: "Demo")
    }
    func logout(refreshToken: String) async throws {}
}

private actor PreviewTokenStore: TokenStore {
    func save(_ tokens: AuthTokens) async throws {}
    func load() async throws -> AuthTokens? { nil }
    func clear() async throws {}
}
