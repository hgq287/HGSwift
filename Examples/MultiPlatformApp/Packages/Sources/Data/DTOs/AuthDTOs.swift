import Foundation
import Domain

public struct LoginRequestDTO: Encodable, Sendable {
    public let username: String
    public let password: String

    public init(username: String, password: String) {
        self.username = username
        self.password = password
    }
}

public struct RegisterRequestDTO: Encodable, Sendable {
    public let username: String
    public let email: String
    public let password: String

    public init(username: String, email: String, password: String) {
        self.username = username
        self.email = email
        self.password = password
    }
}

public struct RefreshTokenRequestDTO: Encodable, Sendable {
    public let refreshToken: String

    public init(refreshToken: String) {
        self.refreshToken = refreshToken
    }
}

public struct UserDTO: Decodable, Sendable {
    public let id: String
    public let username: String
    public let email: String
    public let displayName: String?
    public let createdAt: Date?

    public init(id: String, username: String, email: String, displayName: String? = nil, createdAt: Date? = nil) {
        self.id = id
        self.username = username
        self.email = email
        self.displayName = displayName
        self.createdAt = createdAt
    }

    public func toDomain() -> User {
        User(
            id: id,
            username: username,
            email: email,
            displayName: displayName ?? username,
            createdAt: createdAt ?? Date()
        )
    }
}

public struct AuthTokensDTO: Decodable, Sendable {
    public let accessToken: String
    public let refreshToken: String
    public let expiresIn: Int?
    public let expiresAt: Date?

    public init(accessToken: String, refreshToken: String, expiresIn: Int? = nil, expiresAt: Date? = nil) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresIn = expiresIn
        self.expiresAt = expiresAt
    }

    public func toDomain(now: Date = Date()) -> AuthTokens {
        let resolvedExpiry = expiresAt ?? now.addingTimeInterval(TimeInterval(expiresIn ?? 3600))
        return AuthTokens(
            accessToken: accessToken,
            refreshToken: refreshToken,
            expiresAt: resolvedExpiry
        )
    }
}

public struct AuthSessionDTO: Decodable, Sendable {
    public let user: UserDTO
    public let tokens: AuthTokensDTO

    public init(user: UserDTO, tokens: AuthTokensDTO) {
        self.user = user
        self.tokens = tokens
    }

    public func toDomain() -> AuthSession {
        AuthSession(user: user.toDomain(), tokens: tokens.toDomain())
    }
}
