import Foundation
import Domain
import Core
import Data
import AuthFeature
import HomeFeature
import SettingsFeature

/// Bridges TokenStore and AuthRepository into HTTPClient's AuthTokenProvider protocol.
private actor LiveAuthTokenProvider: AuthTokenProvider {
    private let tokenStore: any TokenStore
    private let baseURL: URL
    private let apiNamespace: String

    init(tokenStore: any TokenStore, baseURL: URL, apiNamespace: String) {
        self.tokenStore = tokenStore
        self.baseURL = baseURL
        self.apiNamespace = apiNamespace
    }

    func accessToken() async -> String? {
        try? await tokenStore.load()?.accessToken
    }

    func refreshAccessToken() async throws -> String? {
        guard let current = try await tokenStore.load() else { return nil }
        let unauthenticatedClient = URLSessionHTTPClient(baseURL: baseURL, apiNamespace: apiNamespace)
        let authRepo = RemoteAuthRepository(httpClient: unauthenticatedClient)
        let refreshed = try await authRepo.refreshToken(current.refreshToken)
        try await tokenStore.save(refreshed)
        return refreshed.accessToken
    }
}

/// Composition root that builds and holds app-wide dependencies once at launch.
@MainActor
public final class DependencyContainer {
    public let config: AppConfig
    public let logger: AppLogger
    public let router: AppRouter
    public let sessionStore: SessionStore
    public let featureFlags: FeatureFlagStore
    public let analytics: any AnalyticsTracker

    public let loginUseCase: LoginUseCase
    public let registerUseCase: RegisterUseCase
    public let logoutUseCase: LogoutUseCase
    public let restoreSessionUseCase: RestoreSessionUseCase
    public let fetchItemsUseCase: FetchItemsUseCase
    public let toggleFavoriteUseCase: ToggleFavoriteUseCase
    public let createItemUseCase: CreateItemUseCase

    public init(
        config: AppConfig,
        authRepository: any AuthRepository,
        itemRepository: any ItemRepository,
        tokenStore: any TokenStore,
        featureFlags: FeatureFlagStore = FeatureFlagStore(),
        analytics: any AnalyticsTracker = NoOpAnalyticsTracker()
    ) {
        self.config = config
        self.logger = AppLogger(subsystem: config.bundleIdentifier, category: .app)
        self.router = AppRouter()
        self.featureFlags = featureFlags
        self.analytics = analytics

        self.loginUseCase = LoginUseCase(authRepository: authRepository, tokenStore: tokenStore)
        self.registerUseCase = RegisterUseCase(authRepository: authRepository, tokenStore: tokenStore)
        self.logoutUseCase = LogoutUseCase(authRepository: authRepository, tokenStore: tokenStore)
        self.restoreSessionUseCase = RestoreSessionUseCase(authRepository: authRepository, tokenStore: tokenStore)

        self.fetchItemsUseCase = FetchItemsUseCase(repository: itemRepository)
        self.toggleFavoriteUseCase = ToggleFavoriteUseCase(repository: itemRepository)
        self.createItemUseCase = CreateItemUseCase(repository: itemRepository)

        self.sessionStore = SessionStore(
            restoreSessionUseCase: restoreSessionUseCase,
            logoutUseCase: logoutUseCase
        )
    }

    /// Builds the appropriate container based on AppConfig.environment (mock vs live backend).
    public static func makeDefault(config: AppConfig = .fromBundle()) -> DependencyContainer {
        if config.environment.usesMockData {
            return .mock(config: config)
        } else {
            return .live(config: config)
        }
    }

    /// Wires real URLSession networking, Keychain storage, and on-disk GRDB SQLite.
    public static func live(config: AppConfig) -> DependencyContainer {
        let tokenStore = KeychainTokenStore(service: config.bundleIdentifier)
        let tokenProvider = LiveAuthTokenProvider(
            tokenStore: tokenStore,
            baseURL: config.apiBaseURL,
            apiNamespace: config.apiNamespace
        )
        let httpClient = URLSessionHTTPClient(
            baseURL: config.apiBaseURL,
            apiNamespace: config.apiNamespace,
            tokenProvider: tokenProvider
        )
        let database = makeDatabase(config: config)
        let authRepository = RemoteAuthRepository(httpClient: httpClient)
        let itemRepository = RemoteItemRepository(httpClient: httpClient, database: database)
        let featureFlags = FeatureFlagStore(
            overrideStore: UserDefaultsFeatureFlagOverrideStore()
        )
        // Plug in third-party trackers (PostHog, Firebase, etc.) alongside ConsoleAnalyticsTracker.
        let analytics = CompositeAnalyticsTracker(trackers: [
            ConsoleAnalyticsTracker(
                logger: AppLogger(subsystem: config.bundleIdentifier, category: .analytics)
            )
        ])

        return DependencyContainer(
            config: config,
            authRepository: authRepository,
            itemRepository: itemRepository,
            tokenStore: tokenStore,
            featureFlags: featureFlags,
            analytics: analytics
        )
    }

    /// Wires stateful in-memory mocks and a local database so the app runs offline out of the box.
    public static func mock(config: AppConfig = AppConfig(environment: .mock)) -> DependencyContainer {
        let tokenStore = InMemoryTokenStore()
        let database = makeDatabase(config: config)
        let authRepository = MockAuthRepository()
        let itemRepository = MockItemRepository(database: database)
        let featureFlags = FeatureFlagStore(
            overrideStore: UserDefaultsFeatureFlagOverrideStore()
        )
        let analytics = CompositeAnalyticsTracker(trackers: [
            ConsoleAnalyticsTracker(
                logger: AppLogger(subsystem: config.bundleIdentifier, category: .analytics)
            )
        ])

        return DependencyContainer(
            config: config,
            authRepository: authRepository,
            itemRepository: itemRepository,
            tokenStore: tokenStore,
            featureFlags: featureFlags,
            analytics: analytics
        )
    }

    /// Lightweight container for SwiftUI Previews.
    public static func preview() -> DependencyContainer {
        let tokenStore = InMemoryTokenStore()
        let database = try? DatabaseManager(inMemory: true)
        return DependencyContainer(
            config: AppConfig(environment: .mock),
            authRepository: MockAuthRepository(simulatedDelayNanoseconds: 0),
            itemRepository: MockItemRepository(database: database),
            tokenStore: tokenStore,
            featureFlags: FeatureFlagStore(overrideStore: InMemoryFeatureFlagOverrideStore()),
            analytics: NoOpAnalyticsTracker()
        )
    }

    public func makeLoginViewModel() -> LoginViewModel {
        LoginViewModel(
            loginUseCase: loginUseCase,
            registerUseCase: registerUseCase,
            analytics: analytics
        ) { [weak sessionStore] session in
            sessionStore?.didAuthenticate(session)
        }
    }

    public func makeHomeViewModel() -> HomeViewModel {
        HomeViewModel(
            fetchItemsUseCase: fetchItemsUseCase,
            toggleFavoriteUseCase: toggleFavoriteUseCase,
            createItemUseCase: createItemUseCase,
            analytics: analytics
        )
    }

    private static func makeDatabase(config: AppConfig) -> any DatabaseManaging {
        if let url = config.databaseURL(), let db = try? DatabaseManager(databaseURL: url) {
            return db
        }
        // Fallback to an in-memory database so launch never crashes.
        return try! DatabaseManager(inMemory: true)
    }
}
