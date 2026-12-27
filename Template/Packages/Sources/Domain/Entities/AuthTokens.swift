import Foundation

/// Access and refresh tokens returned after authentication.
public struct AuthTokens: Equatable, Sendable, Codable {
    public let accessToken: String
    public let refreshToken: String
    public let expiresAt: Date

    public init(accessToken: String, refreshToken: String, expiresAt: Date) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresAt = expiresAt
    }

    public func isExpired(asOf date: Date = Date()) -> Bool {
        expiresAt <= date
    }
}
