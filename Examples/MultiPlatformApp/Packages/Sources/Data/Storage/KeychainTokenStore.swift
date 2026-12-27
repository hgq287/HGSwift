import Foundation
import Security
import Domain

/// Stores auth tokens securely in the Apple Keychain.
public actor KeychainTokenStore: TokenStore {
    private let service: String
    private let account: String

    public init(service: String = "com.hgswift.MultiPlatformApp", account: String = "auth_tokens") {
        self.service = service
        self.account = account
    }

    public func save(_ tokens: AuthTokens) async throws {
        let data = try JSONEncoder().encode(tokens)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        // Remove any existing item before adding the updated one.
        SecItemDelete(query as CFDictionary)

        var attributes = query
        attributes[kSecValueData as String] = data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly

        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw AppError.storageFailed("Could not save tokens to Keychain (status \(status)).")
        }
    }

    public func load() async throws -> AuthTokens? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess, let data = result as? Data else {
            throw AppError.storageFailed("Could not load tokens from Keychain (status \(status)).")
        }

        return try JSONDecoder().decode(AuthTokens.self, from: data)
    }

    public func clear() async throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw AppError.storageFailed("Could not clear Keychain tokens (status \(status)).")
        }
    }
}

/// In-memory token store used for tests, previews, and local mock mode.
public actor InMemoryTokenStore: TokenStore {
    private var tokens: AuthTokens?

    public init(initialTokens: AuthTokens? = nil) {
        self.tokens = initialTokens
    }

    public func save(_ tokens: AuthTokens) async throws {
        self.tokens = tokens
    }

    public func load() async throws -> AuthTokens? {
        tokens
    }

    public func clear() async throws {
        tokens = nil
    }
}
