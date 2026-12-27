import Foundation

/// Securely stores and retrieves auth tokens on the device.
public protocol TokenStore: Sendable {
    func save(_ tokens: AuthTokens) async throws
    func load() async throws -> AuthTokens?
    func clear() async throws
}
