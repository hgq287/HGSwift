import Foundation
import GRDB
import Domain
import Core

/// Local database contract used by repositories.
public protocol DatabaseManaging: Sendable {
    func saveItems(_ items: [Item]) async throws
    func saveItem(_ item: Item) async throws
    func fetchItems() async throws -> [Item]
    func fetchItem(id: String) async throws -> Item?
    func deleteAllItems() async throws
    func saveUser(_ user: User) async throws
    func fetchUsers() async throws -> [User]
}

private struct ItemRecord: Codable, FetchableRecord, PersistableRecord, Sendable {
    static let databaseTableName = "items"

    var id: String
    var title: String
    var subtitle: String
    var category: String
    var isFavorite: Bool
    var updatedAt: Date

    init(from item: Item) {
        self.id = item.id
        self.title = item.title
        self.subtitle = item.subtitle
        self.category = item.category
        self.isFavorite = item.isFavorite
        self.updatedAt = item.updatedAt
    }

    func toDomain() -> Item {
        Item(
            id: id,
            title: title,
            subtitle: subtitle,
            category: category,
            isFavorite: isFavorite,
            updatedAt: updatedAt
        )
    }
}

private struct UserRecord: Codable, FetchableRecord, PersistableRecord, Sendable {
    static let databaseTableName = "users"

    var id: String
    var username: String
    var email: String
    var displayName: String
    var createdAt: Date

    init(from user: User) {
        self.id = user.id
        self.username = user.username
        self.email = user.email
        self.displayName = user.displayName
        self.createdAt = user.createdAt
    }

    func toDomain() -> User {
        User(
            id: id,
            username: username,
            email: email,
            displayName: displayName,
            createdAt: createdAt
        )
    }
}

/// Actor-isolated GRDB wrapper with versioned migrations and an in-memory mode for tests.
public actor DatabaseManager: DatabaseManaging {
    private let dbWriter: any DatabaseWriter
    private let logger: AppLogger

    /// Opens an on-disk SQLite database at the given URL.
    public init(databaseURL: URL, logger: AppLogger = AppLogger(category: .storage)) throws {
        self.logger = logger
        self.dbWriter = try DatabasePool(path: databaseURL.path)
        try Self.migrator.migrate(dbWriter)
        logger.info("Opened database at \(databaseURL.lastPathComponent)")
    }

    /// Creates an in-memory SQLite database for tests and SwiftUI previews.
    public init(inMemory: Bool = true, logger: AppLogger = AppLogger(category: .storage)) throws {
        self.logger = logger
        self.dbWriter = try DatabaseQueue()
        try Self.migrator.migrate(dbWriter)
    }

    private static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()

        migrator.registerMigration("v1_create_users") { db in
            try db.create(table: UserRecord.databaseTableName, ifNotExists: true) { t in
                t.primaryKey("id", .text)
                t.column("username", .text).notNull()
                t.column("email", .text).notNull()
                t.column("displayName", .text).notNull()
                t.column("createdAt", .datetime).notNull()
            }
        }

        migrator.registerMigration("v2_create_items") { db in
            try db.create(table: ItemRecord.databaseTableName, ifNotExists: true) { t in
                t.primaryKey("id", .text)
                t.column("title", .text).notNull()
                t.column("subtitle", .text).notNull()
                t.column("category", .text).notNull()
                t.column("isFavorite", .boolean).notNull().defaults(to: false)
                t.column("updatedAt", .datetime).notNull()
            }
        }

        return migrator
    }

    public func saveItems(_ items: [Item]) async throws {
        let records = items.map(ItemRecord.init(from:))
        do {
            try await dbWriter.write { db in
                for record in records {
                    try record.save(db)
                }
            }
        } catch {
            logger.error("Failed to save items: \(error.localizedDescription)")
            throw AppError.storageFailed(error.localizedDescription)
        }
    }

    public func saveItem(_ item: Item) async throws {
        let record = ItemRecord(from: item)
        do {
            try await dbWriter.write { db in
                try record.save(db)
            }
        } catch {
            logger.error("Failed to save item: \(error.localizedDescription)")
            throw AppError.storageFailed(error.localizedDescription)
        }
    }

    public func fetchItems() async throws -> [Item] {
        do {
            return try await dbWriter.read { db in
                try ItemRecord
                    .order(Column("updatedAt").desc)
                    .fetchAll(db)
                    .map { $0.toDomain() }
            }
        } catch {
            logger.error("Failed to fetch items: \(error.localizedDescription)")
            throw AppError.storageFailed(error.localizedDescription)
        }
    }

    public func fetchItem(id: String) async throws -> Item? {
        do {
            return try await dbWriter.read { db in
                try ItemRecord.fetchOne(db, key: id)?.toDomain()
            }
        } catch {
            logger.error("Failed to fetch item \(id): \(error.localizedDescription)")
            throw AppError.storageFailed(error.localizedDescription)
        }
    }

    public func deleteAllItems() async throws {
        do {
            try await dbWriter.write { db in
                _ = try ItemRecord.deleteAll(db)
            }
        } catch {
            throw AppError.storageFailed(error.localizedDescription)
        }
    }

    public func saveUser(_ user: User) async throws {
        let record = UserRecord(from: user)
        do {
            try await dbWriter.write { db in
                try record.save(db)
            }
        } catch {
            logger.error("Failed to save user: \(error.localizedDescription)")
            throw AppError.storageFailed(error.localizedDescription)
        }
    }

    public func fetchUsers() async throws -> [User] {
        do {
            return try await dbWriter.read { db in
                try UserRecord.fetchAll(db).map { $0.toDomain() }
            }
        } catch {
            logger.error("Failed to fetch users: \(error.localizedDescription)")
            throw AppError.storageFailed(error.localizedDescription)
        }
    }
}
