import Foundation

/// Supplies and refreshes bearer tokens for authenticated HTTP requests.
public protocol AuthTokenProvider: Sendable {
    func accessToken() async -> String?
    func refreshAccessToken() async throws -> String?
}

/// Protocol for sending HTTP requests and decoding JSON responses.
public protocol HTTPClient: Sendable {
    func send<T: Decodable & Sendable>(_ endpoint: Endpoint, as type: T.Type) async throws -> T
    func send(_ endpoint: Endpoint) async throws
}
