import Foundation

/// Handles user authentication against a remote backend or local mock.
public protocol AuthRepository: Sendable {
    func login(username: String, password: String) async throws -> AuthSession
    func register(username: String, email: String, password: String) async throws -> AuthSession
    func refreshToken(_ refreshToken: String) async throws -> AuthTokens
    func currentUser(accessToken: String) async throws -> User
    func logout(refreshToken: String) async throws
}
