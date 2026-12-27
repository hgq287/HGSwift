import Foundation

/// Validates credentials, signs the user in, and saves their tokens.
public struct LoginUseCase: Sendable {
    private let authRepository: any AuthRepository
    private let tokenStore: any TokenStore

    public init(authRepository: any AuthRepository, tokenStore: any TokenStore) {
        self.authRepository = authRepository
        self.tokenStore = tokenStore
    }

    public func execute(username: String, password: String) async throws -> AuthSession {
        let trimmedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedUsername.isEmpty else {
            throw AppError.invalidInput("Please enter your username.")
        }
        guard !password.isEmpty else {
            throw AppError.invalidInput("Please enter your password.")
        }

        let session = try await authRepository.login(username: trimmedUsername, password: password)
        try await tokenStore.save(session.tokens)
        return session
    }
}
