import Foundation
import Testing
@testable import Data
import Domain

@Suite("Data Layer")
struct DatabaseAndRepositoriesTests {
    @Test("DatabaseManager persists and reads users and items in memory")
    func inMemoryDatabaseCRUD() async throws {
        let db = try DatabaseManager(inMemory: true)

        let user = User(id: "u1", username: "hgq", email: "hgq@example.com", displayName: "Hg Q")
        try await db.saveUser(user)
        let users = try await db.fetchUsers()
        #expect(users.count == 1)
        #expect(users.first?.username == "hgq")

        let item = Item(id: "i1", title: "Task 1", subtitle: "Details", category: "Work", isFavorite: true)
        try await db.saveItem(item)
        let fetched = try await db.fetchItem(id: "i1")
        #expect(fetched?.title == "Task 1")
        #expect(fetched?.isFavorite == true)
    }

    @Test("MockAuthRepository handles login, duplicate registration, and token refresh")
    func mockAuthRepositoryFlow() async throws {
        let repo = MockAuthRepository(simulatedDelayNanoseconds: 0)

        let demoSession = try await repo.login(username: "demo", password: "password123")
        #expect(demoSession.user.username == "demo")

        let newSession = try await repo.register(username: "alice", email: "alice@example.com", password: "secret123")
        #expect(newSession.user.username == "alice")

        await #expect(throws: AppError.conflict("That username is already taken.")) {
            _ = try await repo.register(username: "alice", email: "alice2@example.com", password: "secret123")
        }

        let refreshed = try await repo.refreshToken(newSession.tokens.refreshToken)
        #expect(refreshed.accessToken != newSession.tokens.accessToken)
    }

    @Test("MockItemRepository caches items in DatabaseManager and toggles favorite")
    func mockItemRepositoryFlow() async throws {
        let db = try DatabaseManager(inMemory: true)
        let repo = MockItemRepository(database: db)

        let items = try await repo.fetchItems(forceRefresh: false)
        #expect(items.count == 3)

        let toggled = try await repo.toggleFavorite(id: "item-2")
        #expect(toggled.isFavorite == true)

        let created = try await repo.createItem(title: "New Item", subtitle: "Fresh", category: "Notes")
        #expect(created.title == "New Item")
        let cached = try await db.fetchItem(id: created.id)
        #expect(cached?.title == "New Item")
    }
}
