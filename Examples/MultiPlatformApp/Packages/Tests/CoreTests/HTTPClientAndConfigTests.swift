import Foundation
import Testing
@testable import Core
import Domain

private final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

private struct SamplePayload: Decodable, Sendable, Equatable {
    let userName: String
}

private actor StubTokenProvider: AuthTokenProvider {
    var token = "expired-token"
    var refreshCount = 0

    func accessToken() async -> String? { token }

    func refreshAccessToken() async throws -> String? {
        refreshCount += 1
        token = "fresh-token"
        return token
    }
}

@Suite("Core Config and HTTPClient", .serialized)
struct HTTPClientAndConfigTests {
    @Test("AppConfig returns safe defaults when bundle keys are missing")
    func configDefaults() {
        let config = AppConfig.fromBundle(Bundle(for: StubURLProtocol.self))
        #expect(config.environment == .mock)
        #expect(config.apiNamespace == "api/v1")
        #expect(!config.databaseName.isEmpty)
    }

    @Test("HTTPClient decodes snake_case JSON and builds namespaced URL")
    func decodesSnakeCaseJSON() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: configuration)

        StubURLProtocol.handler = { request in
            #expect(request.url?.absoluteString == "https://api.example.com/api/v1/profile")
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            let data = Data(#"{"user_name":"hgq"}"#.utf8)
            return (response, data)
        }

        let client = URLSessionHTTPClient(baseURL: URL(string: "https://api.example.com")!, session: session)
        let payload = try await client.send(Endpoint(path: "/profile", requiresAuth: false), as: SamplePayload.self)
        #expect(payload == SamplePayload(userName: "hgq"))
    }

    @Test("HTTPClient refreshes token and retries once on 401")
    func retriesAfterTokenRefresh() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: configuration)
        let provider = StubTokenProvider()

        StubURLProtocol.handler = { request in
            let authHeader = request.value(forHTTPHeaderField: "Authorization")
            if authHeader == "Bearer expired-token" {
                let response = HTTPURLResponse(url: request.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
                return (response, Data())
            }
            #expect(authHeader == "Bearer fresh-token")
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data(#"{"user_name":"refreshed"}"#.utf8))
        }

        let client = URLSessionHTTPClient(
            baseURL: URL(string: "https://api.example.com")!,
            session: session,
            tokenProvider: provider
        )
        let payload = try await client.send(Endpoint(path: "/me", requiresAuth: true), as: SamplePayload.self)
        let refreshCount = await provider.refreshCount

        #expect(payload.userName == "refreshed")
        #expect(refreshCount == 1)
    }

    @Test("HTTPClient maps 404 to AppError.notFound")
    func mapsNotFoundError() async {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: configuration)

        StubURLProtocol.handler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 404, httpVersion: nil, headerFields: nil)!
            return (response, Data())
        }

        let client = URLSessionHTTPClient(baseURL: URL(string: "https://api.example.com")!, session: session)
        await #expect(throws: AppError.notFound) {
            _ = try await client.send(Endpoint(path: "/missing", requiresAuth: false), as: SamplePayload.self)
        }
    }
}
