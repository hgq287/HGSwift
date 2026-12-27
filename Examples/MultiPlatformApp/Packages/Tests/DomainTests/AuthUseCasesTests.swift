import Foundation
import Testing
@testable import Domain

private actor FakeTokenStore: TokenStore {
    var tokens: AuthTokens?

    init(tokens: AuthTokens? = nil) {
        self.tokens = tokens
    }

    func save(_ tokens: AuthTokens) async throws {
        self.tokens = tokens
    }

    func load() async throws -> AuthTokens? {
        tokens
    }

    func clear() async throws {
        tokens = nil
    }
}

private actor FakeAuthRepository: AuthRepository {
    var shouldFailLogin = false
    var refreshCallCount = 0
    var logoutCallCount = 0

    func login(username: String, password: String) async throws -> AuthSession {
        if shouldFailLogin {
            throw AppError.unauthorized
        }
        return AuthSession(
            user: User(id: "u1", username: username, email: "\(username)@example.com", displayName: username),
            tokens: AuthTokens(accessToken: "access-1", refreshToken: "refresh-1", expiresAt: Date().addingTimeInterval(3600))
        )
    }

    func register(username: String, email: String, password: String) async throws -> AuthSession {
        AuthSession(
            user: User(id: "u2", username: username, email: email, displayName: username),
            tokens: AuthTokens(accessToken: "access-2", refreshToken: "refresh-2", expiresAt: Date().addingTimeInterval(3600))
        )
    }

    func refreshToken(_ refreshToken: String) async throws -> AuthTokens {
        refreshCallCount += 1
        return AuthTokens(accessToken: "new-access", refreshToken: "new-refresh", expiresAt: Date().addingTimeInterval(3600))
    }

    func currentUser(accessToken: String) async throws -> User {
        User(id: "u1", username: "demo", email: "demo@example.com", displayName: "Demo")
    }

    func logout(refreshToken: String) async throws {
        logoutCallCount += 1
    }
}

@Suite("Auth Use Cases")
struct AuthUseCasesTests {
    @Test("Login saves tokens and returns session")
    func loginSuccess() async throws {
        let repo = FakeAuthRepository()
        let store = FakeTokenStore()
        let useCase = LoginUseCase(authRepository: repo, tokenStore: store)

        let session = try await useCase.execute(username: "demo", password: "password123")
        let saved = try await store.load()

        #expect(session.user.username == "demo")
        #expect(saved?.accessToken == "access-1")
    }

    @Test("Login rejects empty username")
    func loginEmptyUsername() async {
        let useCase = LoginUseCase(authRepository: FakeAuthRepository(), tokenStore: FakeTokenStore())

        await #expect(throws: AppError.invalidInput("Please enter your username.")) {
            _ = try await useCase.execute(username: "   ", password: "secret")
        }
    }

    @Test("Register validates email and password length")
    func registerValidation() async {
        let useCase = RegisterUseCase(authRepository: FakeAuthRepository(), tokenStore: FakeTokenStore())

        await #expect(throws: AppError.invalidInput("Please enter a valid email address.")) {
            _ = try await useCase.execute(username: "alice", email: "invalid-email", password: "password123")
        }

        await #expect(throws: AppError.invalidInput("Password must be at least 6 characters.")) {
            _ = try await useCase.execute(username: "alice", email: "alice@example.com", password: "123")
        }
    }

    @Test("RestoreSession refreshes expired tokens")
    func restoreExpiredSession() async throws {
        let repo = FakeAuthRepository()
        let expired = AuthTokens(accessToken: "old", refreshToken: "r1", expiresAt: Date().addingTimeInterval(-60))
        let store = FakeTokenStore(tokens: expired)
        let useCase = RestoreSessionUseCase(authRepository: repo, tokenStore: store)

        let session = await useCase.execute()
        let refreshedCount = await repo.refreshCallCount
        let saved = try await store.load()

        #expect(session != nil)
        #expect(refreshedCount == 1)
        #expect(saved?.accessToken == "new-access")
    }

    @Test("Logout clears saved tokens")
    func logoutClearsTokens() async throws {
        let repo = FakeAuthRepository()
        let tokens = AuthTokens(accessToken: "a1", refreshToken: "r1", expiresAt: Date().addingTimeInterval(3600))
        let store = FakeTokenStore(tokens: tokens)
        let useCase = LogoutUseCase(authRepository: repo, tokenStore: store)

        await useCase.execute()

        let remaining = try await store.load()
        let logoutCount = await repo.logoutCallCount
        #expect(remaining == nil)
        #expect(logoutCount == 1)
    }
}
