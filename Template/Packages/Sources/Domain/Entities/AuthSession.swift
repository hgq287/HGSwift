import Foundation

/// An active session combining the user profile and their auth tokens.
public struct AuthSession: Equatable, Sendable, Codable {
    public let user: User
    public let tokens: AuthTokens

    public init(user: User, tokens: AuthTokens) {
        self.user = user
        self.tokens = tokens
    }
}
