import Foundation
import Observation
import Domain
import Core

/// Drives the Sign In / Sign Up screen.
@Observable
@MainActor
public final class LoginViewModel {
    public enum Mode: String, CaseIterable, Hashable, Sendable {
        case signIn = "Sign In"
        case signUp = "Sign Up"
    }

    public var mode: Mode = .signIn
    public var username: String = "demo"
    public var email: String = ""
    public var password: String = "password123"
    public var isLoading: Bool = false
    public var errorMessage: String?

    private let loginUseCase: LoginUseCase
    private let registerUseCase: RegisterUseCase
    private let onAuthenticated: @MainActor (AuthSession) -> Void
    private let logger: AppLogger
    private let analytics: any AnalyticsTracker

    public init(
        loginUseCase: LoginUseCase,
        registerUseCase: RegisterUseCase,
        logger: AppLogger = AppLogger(category: .auth),
        analytics: any AnalyticsTracker = NoOpAnalyticsTracker(),
        onAuthenticated: @escaping @MainActor (AuthSession) -> Void
    ) {
        self.loginUseCase = loginUseCase
        self.registerUseCase = registerUseCase
        self.logger = logger
        self.analytics = analytics
        self.onAuthenticated = onAuthenticated
    }

    public func submit() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let method = mode == .signIn ? "sign_in" : "sign_up"

        do {
            let session: AuthSession
            switch mode {
            case .signIn:
                session = try await loginUseCase.execute(username: username, password: password)
            case .signUp:
                session = try await registerUseCase.execute(username: username, email: email, password: password)
            }
            logger.info("Authenticated user \(session.user.username)")
            analytics.track(.loginSucceeded(method: method))
            onAuthenticated(session)
        } catch {
            errorMessage = error.localizedDescription
            logger.warning("Authentication failed: \(error.localizedDescription)")
            analytics.track(.loginFailed(method: method, reason: error.localizedDescription))
        }
    }
}
