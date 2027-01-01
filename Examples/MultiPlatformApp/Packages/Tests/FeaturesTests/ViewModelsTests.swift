import Foundation
import os
import Testing
@testable import AuthFeature
@testable import HomeFeature
import Core
import Domain

private final class SpyTracker: AnalyticsTracker {
    private let storage = OSAllocatedUnfairLock<[AnalyticsEvent]>(initialState: [])

    func track(_ event: AnalyticsEvent) {
        storage.withLock { $0.append(event) }
    }

    func events() -> [AnalyticsEvent] {
        storage.withLock { $0 }
    }
}

private actor TestAuthRepo: AuthRepository {
    func login(username: String, password: String) async throws -> AuthSession {
        guard username == "demo", password == "password123" else {
            throw AppError.unauthorized
        }
        return AuthSession(
            user: User(id: "1", username: "demo", email: "demo@example.com", displayName: "Demo"),
            tokens: AuthTokens(accessToken: "a", refreshToken: "r", expiresAt: Date().addingTimeInterval(3600))
        )
    }

    func register(username: String, email: String, password: String) async throws -> AuthSession {
        AuthSession(
            user: User(id: "2", username: username, email: email, displayName: username),
            tokens: AuthTokens(accessToken: "a", refreshToken: "r", expiresAt: Date().addingTimeInterval(3600))
        )
    }

    func refreshToken(_ refreshToken: String) async throws -> AuthTokens {
        AuthTokens(accessToken: "a", refreshToken: "r", expiresAt: Date().addingTimeInterval(3600))
    }

    func currentUser(accessToken: String) async throws -> User {
        User(id: "1", username: "demo", email: "demo@example.com", displayName: "Demo")
    }

    func logout(refreshToken: String) async throws {}
}

private actor TestTokenStore: TokenStore {
    var tokens: AuthTokens?
    func save(_ tokens: AuthTokens) async throws { self.tokens = tokens }
    func load() async throws -> AuthTokens? { tokens }
    func clear() async throws { tokens = nil }
}

private actor TestItemRepo: ItemRepository {
    var items: [Item] = [
        Item(id: "1", title: "Swift Architecture", subtitle: "Clean layers", category: "Architecture", isFavorite: false),
        Item(id: "2", title: "Design Tokens", subtitle: "Colors and spacing", category: "UI", isFavorite: true)
    ]

    func fetchItems(forceRefresh: Bool) async throws -> [Item] { items }
    func fetchItem(id: String) async throws -> Item {
        guard let item = items.first(where: { $0.id == id }) else { throw AppError.notFound }
        return item
    }
    func toggleFavorite(id: String) async throws -> Item {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { throw AppError.notFound }
        items[idx].isFavorite.toggle()
        return items[idx]
    }
    func createItem(title: String, subtitle: String, category: String) async throws -> Item {
        let item = Item(id: "3", title: title, subtitle: subtitle, category: category)
        items.insert(item, at: 0)
        return item
    }
}

@Suite("Feature ViewModels")
struct ViewModelsTests {
    @MainActor
    @Test("LoginViewModel authenticates valid user, tracks event, and invokes callback")
    func loginViewModelSuccess() async {
        let repo = TestAuthRepo()
        let store = TestTokenStore()
        let tracker = SpyTracker()
        var signedInUser: User?

        let vm = LoginViewModel(
            loginUseCase: LoginUseCase(authRepository: repo, tokenStore: store),
            registerUseCase: RegisterUseCase(authRepository: repo, tokenStore: store),
            analytics: tracker
        ) { session in
            signedInUser = session.user
        }

        await vm.submit()

        #expect(signedInUser?.username == "demo")
        #expect(vm.errorMessage == nil)
        #expect(vm.isLoading == false)
        #expect(tracker.events() == [.loginSucceeded(method: "sign_in")])
    }

    @MainActor
    @Test("LoginViewModel tracks failure event when credentials are invalid")
    func loginViewModelFailure() async {
        let repo = TestAuthRepo()
        let store = TestTokenStore()
        let tracker = SpyTracker()

        let vm = LoginViewModel(
            loginUseCase: LoginUseCase(authRepository: repo, tokenStore: store),
            registerUseCase: RegisterUseCase(authRepository: repo, tokenStore: store),
            analytics: tracker
        ) { _ in }

        vm.password = "wrong"
        await vm.submit()

        #expect(vm.errorMessage != nil)
        #expect(tracker.events().count == 1)
        #expect(tracker.events().first?.name == "auth_login_failed")
        #expect(tracker.events().first?.properties["method"] == "sign_in")
    }

    @MainActor
    @Test("HomeViewModel loads, filters, adds items, and tracks analytics")
    func homeViewModelFlow() async {
        let repo = TestItemRepo()
        let tracker = SpyTracker()
        let vm = HomeViewModel(
            fetchItemsUseCase: FetchItemsUseCase(repository: repo),
            toggleFavoriteUseCase: ToggleFavoriteUseCase(repository: repo),
            createItemUseCase: CreateItemUseCase(repository: repo),
            analytics: tracker
        )

        await vm.load()
        #expect(vm.items.count == 2)

        vm.searchText = "Design"
        #expect(vm.filteredItems.count == 1)
        #expect(vm.filteredItems.first?.id == "2")

        vm.searchText = ""
        let added = await vm.addItem(title: "Networking", subtitle: "URLSession client", category: "Core")
        #expect(added == true)
        #expect(vm.items.count == 3)
        #expect(tracker.events() == [.itemAdded(category: "Core")])
    }
}
