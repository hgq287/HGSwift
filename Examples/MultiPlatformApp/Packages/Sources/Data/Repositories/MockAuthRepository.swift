import Foundation
import Domain

/// Stateful in-memory auth repository for local development, tests, and previews.
public actor MockAuthRepository: AuthRepository {
    private struct Account {
        let user: User
        let password: String
    }

    private var accounts: [String: Account]
    private var activeAccessTokens: [String: String] = [:]
    private var activeRefreshTokens: [String: String] = [:]
    private let simulatedDelayNanoseconds: UInt64

    public init(simulatedDelayNanoseconds: UInt64 = 150_000_000) {
        self.simulatedDelayNanoseconds = simulatedDelayNanoseconds
        let demoUser = User(
            id: "user-demo-1",
            username: "demo",
            email: "demo@example.com",
            displayName: "Demo User"
        )
        self.accounts = [
            "demo": Account(user: demoUser, password: "password123")
        ]
    }

    public func login(username: String, password: String) async throws -> AuthSession {
        try await simulateDelay()
        let key = username.lowercased()
        guard let account = accounts[key], account.password == password else {
            throw AppError.unauthorized
        }
        let tokens = issueTokens(for: account.user.id)
        return AuthSession(user: account.user, tokens: tokens)
    }

    public func register(username: String, email: String, password: String) async throws -> AuthSession {
        try await simulateDelay()
        let key = username.lowercased()
        if accounts[key] != nil {
            throw AppError.conflict("That username is already taken.")
        }

        let user = User(
            id: "user-\(UUID().uuidString.prefix(8))",
            username: username,
            email: email,
            displayName: username
        )
        accounts[key] = Account(user: user, password: password)
        let tokens = issueTokens(for: user.id)
        return AuthSession(user: user, tokens: tokens)
    }

    public func refreshToken(_ refreshToken: String) async throws -> AuthTokens {
        try await simulateDelay()
        guard let userId = activeRefreshTokens[refreshToken] else {
            throw AppError.unauthorized
        }
        activeRefreshTokens.removeValue(forKey: refreshToken)
        return issueTokens(for: userId)
    }

    public func currentUser(accessToken: String) async throws -> User {
        guard let userId = activeAccessTokens[accessToken],
              let account = accounts.values.first(where: { $0.user.id == userId }) else {
            throw AppError.unauthorized
        }
        return account.user
    }

    public func logout(refreshToken: String) async throws {
        activeRefreshTokens.removeValue(forKey: refreshToken)
    }

    private func issueTokens(for userId: String) -> AuthTokens {
        let access = "mock_access_\(UUID().uuidString)"
        let refresh = "mock_refresh_\(UUID().uuidString)"
        activeAccessTokens[access] = userId
        activeRefreshTokens[refresh] = userId
        return AuthTokens(
            accessToken: access,
            refreshToken: refresh,
            expiresAt: Date().addingTimeInterval(3600)
        )
    }

    private func simulateDelay() async throws {
        guard simulatedDelayNanoseconds > 0 else { return }
        try await Task.sleep(nanoseconds: simulatedDelayNanoseconds)
    }
}
