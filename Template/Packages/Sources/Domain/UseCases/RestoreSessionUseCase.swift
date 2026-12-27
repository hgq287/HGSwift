import Foundation

/// Restores a previous session at launch, refreshing expired tokens if needed.
public struct RestoreSessionUseCase: Sendable {
    private let authRepository: any AuthRepository
    private let tokenStore: any TokenStore

    public init(authRepository: any AuthRepository, tokenStore: any TokenStore) {
        self.authRepository = authRepository
        self.tokenStore = tokenStore
    }

    public func execute() async -> AuthSession? {
        guard var tokens = try? await tokenStore.load() else {
            return nil
        }

        do {
            if tokens.isExpired() {
                tokens = try await authRepository.refreshToken(tokens.refreshToken)
                try await tokenStore.save(tokens)
            }
            let user = try await authRepository.currentUser(accessToken: tokens.accessToken)
            return AuthSession(user: user, tokens: tokens)
        } catch {
            try? await tokenStore.clear()
            return nil
        }
    }
}
