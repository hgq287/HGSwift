import Foundation
import Testing
@testable import Data
import Core
import Domain

/// Token provider used by contract tests to exercise automatic 401 refresh & retry.
private actor ContractTokenProvider: AuthTokenProvider {
    private let tokenStore: InMemoryTokenStore
    private let authRepository: RemoteAuthRepository

    init(tokenStore: InMemoryTokenStore, authRepository: RemoteAuthRepository) {
        self.tokenStore = tokenStore
        self.authRepository = authRepository
    }

    func accessToken() async -> String? {
        try? await tokenStore.load()?.accessToken
    }

    func refreshAccessToken() async throws -> String? {
        guard let current = try await tokenStore.load() else { return nil }
        let refreshed = try await authRepository.refreshToken(current.refreshToken)
        try await tokenStore.save(refreshed)
        return refreshed.accessToken
    }
}

/// Runs against the local Node mock server when MOCK_SERVER_URL is set (e.g. http://localhost:4010).
/// Skips gracefully during offline unit test runs when the server is not configured.
private enum ContractTestConfig {
    static var baseURLString: String? {
        ProcessInfo.processInfo.environment["MOCK_SERVER_URL"]
    }

    static var isEnabled: Bool {
        baseURLString != nil
    }
}

@Suite("Mock Backend Contract Tests", .serialized, .enabled(if: ContractTestConfig.isEnabled))
struct ContractTests {
    private var baseURL: URL {
        URL(string: ContractTestConfig.baseURLString ?? "http://localhost:4010")!
    }

    private func resetMockServer() async throws {
        var request = URLRequest(url: baseURL.appendingPathComponent("_mock/reset"))
        request.httpMethod = "POST"
        let (_, response) = try await URLSession.shared.data(for: request)
        let http = try #require(response as? HTTPURLResponse)
        #expect(http.statusCode == 200)
    }

    @Test("Full auth and items lifecycle works against local mock server")
    func fullAuthAndItemsLifecycle() async throws {
        try await resetMockServer()

        let tokenStore = InMemoryTokenStore()
        let unauthenticatedClient = URLSessionHTTPClient(baseURL: baseURL, apiNamespace: "api/v1")
        let authRepo = RemoteAuthRepository(httpClient: unauthenticatedClient)

        // Login with demo credentials
        let session = try await authRepo.login(username: "demo", password: "password123")
        #expect(session.user.username == "demo")
        try await tokenStore.save(session.tokens)

        // Fetch profile via /auth/me
        let me = try await authRepo.currentUser(accessToken: session.tokens.accessToken)
        #expect(me.id == session.user.id)

        // Authenticated client + GRDB local cache
        let provider = ContractTokenProvider(tokenStore: tokenStore, authRepository: authRepo)
        let authedClient = URLSessionHTTPClient(baseURL: baseURL, apiNamespace: "api/v1", tokenProvider: provider)
        let db = try DatabaseManager(inMemory: true)
        let itemRepo = RemoteItemRepository(httpClient: authedClient, database: db)

        // List items
        let items = try await itemRepo.fetchItems(forceRefresh: true)
        #expect(items.count == 3)

        // Create item
        let created = try await itemRepo.createItem(
            title: "Contract Tested Item",
            subtitle: "Verified end-to-end against mock server",
            category: "Testing"
        )
        #expect(created.title == "Contract Tested Item")

        // Toggle favorite
        let favorited = try await itemRepo.toggleFavorite(id: created.id)
        #expect(favorited.isFavorite == true)

        // Logout revokes token
        let authedAuthRepo = RemoteAuthRepository(httpClient: authedClient)
        try await authedAuthRepo.logout(refreshToken: session.tokens.refreshToken)

        await #expect(throws: AppError.unauthorized) {
            _ = try await authRepo.currentUser(accessToken: session.tokens.accessToken)
        }
    }

    @Test("HTTPClient automatically refreshes token on 401 and retries request")
    func automatic401RefreshAndRetry() async throws {
        try await resetMockServer()

        let unauthenticatedClient = URLSessionHTTPClient(baseURL: baseURL, apiNamespace: "api/v1")
        let authRepo = RemoteAuthRepository(httpClient: unauthenticatedClient)
        let session = try await authRepo.login(username: "demo", password: "password123")

        // Store a stale access token paired with the valid refresh token
        let staleTokens = AuthTokens(
            accessToken: "invalid-expired-token",
            refreshToken: session.tokens.refreshToken,
            expiresAt: session.tokens.expiresAt
        )
        let tokenStore = InMemoryTokenStore(initialTokens: staleTokens)
        let provider = ContractTokenProvider(tokenStore: tokenStore, authRepository: authRepo)
        let authedClient = URLSessionHTTPClient(baseURL: baseURL, apiNamespace: "api/v1", tokenProvider: provider)
        let db = try DatabaseManager(inMemory: true)
        let itemRepo = RemoteItemRepository(httpClient: authedClient, database: db)

        let items = try await itemRepo.fetchItems(forceRefresh: true)
        let updatedTokens = try await tokenStore.load()

        #expect(items.count == 3)
        #expect(updatedTokens?.accessToken != "invalid-expired-token")
    }

    @Test("Scenario headers map HTTP error codes cleanly to AppError")
    func scenarioHeadersMapErrors() async throws {
        try await resetMockServer()

        let unauthenticatedClient = URLSessionHTTPClient(baseURL: baseURL, apiNamespace: "api/v1")
        let authRepo = RemoteAuthRepository(httpClient: unauthenticatedClient)
        let session = try await authRepo.login(username: "demo", password: "password123")
        let authHeader = "Bearer \(session.tokens.accessToken)"

        let cases: [(String, (AppError) -> Bool)] = [
            ("401", { $0 == .unauthorized }),
            ("404", { $0 == .notFound }),
            ("422", { if case .invalidInput = $0 { return true }; return false }),
            ("429", { if case .serverError(let code, _) = $0 { return code == 429 }; return false }),
            ("500", { if case .serverError(let code, _) = $0 { return code == 500 }; return false })
        ]

        for (code, matcher) in cases {
            let endpoint = Endpoint(
                path: "/items",
                method: .get,
                headers: [
                    "Authorization": authHeader,
                    "x-mock-response-code": code
                ],
                requiresAuth: false
            )
            do {
                _ = try await unauthenticatedClient.send(endpoint, as: ItemsResponseDTO.self)
                Issue.record("Expected error for x-mock-response-code: \(code)")
            } catch let error as AppError {
                #expect(matcher(error), "Unexpected AppError \(error) for status \(code)")
            }
        }
    }
}
