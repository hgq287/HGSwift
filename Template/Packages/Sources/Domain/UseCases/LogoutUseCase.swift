import Foundation

/// Ends the user's session and clears locally saved tokens.
public struct LogoutUseCase: Sendable {
    private let authRepository: any AuthRepository
    private let tokenStore: any TokenStore

    public init(authRepository: any AuthRepository, tokenStore: any TokenStore) {
        self.authRepository = authRepository
        self.tokenStore = tokenStore
    }

    public func execute() async {
        if let tokens = try? await tokenStore.load() {
            try? await authRepository.logout(refreshToken: tokens.refreshToken)
        }
        try? await tokenStore.clear()
    }
}
