import Foundation

/// Validates registration fields, creates an account, and saves the new tokens.
public struct RegisterUseCase: Sendable {
    private let authRepository: any AuthRepository
    private let tokenStore: any TokenStore

    public init(authRepository: any AuthRepository, tokenStore: any TokenStore) {
        self.authRepository = authRepository
        self.tokenStore = tokenStore
    }

    public func execute(username: String, email: String, password: String) async throws -> AuthSession {
        let trimmedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)

        guard trimmedUsername.count >= 3 else {
            throw AppError.invalidInput("Username must be at least 3 characters.")
        }
        guard trimmedEmail.contains("@"), trimmedEmail.contains(".") else {
            throw AppError.invalidInput("Please enter a valid email address.")
        }
        guard password.count >= 6 else {
            throw AppError.invalidInput("Password must be at least 6 characters.")
        }

        let session = try await authRepository.register(
            username: trimmedUsername,
            email: trimmedEmail,
            password: password
        )
        try await tokenStore.save(session.tokens)
        return session
    }
}
