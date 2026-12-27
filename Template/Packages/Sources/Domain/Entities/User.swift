import Foundation

/// A signed-in user in the app.
public struct User: Identifiable, Equatable, Hashable, Sendable, Codable {
    public let id: String
    public let username: String
    public let email: String
    public let displayName: String
    public let createdAt: Date

    public init(
        id: String,
        username: String,
        email: String,
        displayName: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.username = username
        self.email = email
        self.displayName = displayName
        self.createdAt = createdAt
    }
}
