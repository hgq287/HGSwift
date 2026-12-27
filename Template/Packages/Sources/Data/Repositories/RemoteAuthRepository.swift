import Foundation
import Domain
import Core

/// Authenticates users against a remote REST API.
public struct RemoteAuthRepository: AuthRepository {
    private let httpClient: any HTTPClient

    public init(httpClient: any HTTPClient) {
        self.httpClient = httpClient
    }

    public func login(username: String, password: String) async throws -> AuthSession {
        let body = try Endpoint.jsonBody(LoginRequestDTO(username: username, password: password))
        let endpoint = Endpoint(path: "/auth/login", method: .post, body: body, requiresAuth: false)
        let dto = try await httpClient.send(endpoint, as: AuthSessionDTO.self)
        return dto.toDomain()
    }

    public func register(username: String, email: String, password: String) async throws -> AuthSession {
        let body = try Endpoint.jsonBody(RegisterRequestDTO(username: username, email: email, password: password))
        let endpoint = Endpoint(path: "/auth/register", method: .post, body: body, requiresAuth: false)
        let dto = try await httpClient.send(endpoint, as: AuthSessionDTO.self)
        return dto.toDomain()
    }

    public func refreshToken(_ refreshToken: String) async throws -> AuthTokens {
        let body = try Endpoint.jsonBody(RefreshTokenRequestDTO(refreshToken: refreshToken))
        let endpoint = Endpoint(path: "/auth/refresh", method: .post, body: body, requiresAuth: false)
        let dto = try await httpClient.send(endpoint, as: AuthTokensDTO.self)
        return dto.toDomain()
    }

    public func currentUser(accessToken: String) async throws -> User {
        let endpoint = Endpoint(
            path: "/auth/me",
            method: .get,
            headers: ["Authorization": "Bearer \(accessToken)"],
            requiresAuth: false
        )
        let dto = try await httpClient.send(endpoint, as: UserDTO.self)
        return dto.toDomain()
    }

    public func logout(refreshToken: String) async throws {
        let body = try Endpoint.jsonBody(RefreshTokenRequestDTO(refreshToken: refreshToken))
        let endpoint = Endpoint(path: "/auth/logout", method: .post, body: body, requiresAuth: true)
        try await httpClient.send(endpoint)
    }
}
