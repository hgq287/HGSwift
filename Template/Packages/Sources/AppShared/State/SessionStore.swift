import Foundation
import Observation
import Domain
import Core

/// Holds the current authentication state for the entire app.
@Observable
@MainActor
public final class SessionStore {
    public enum State: Equatable, Sendable {
        case restoring
        case unauthenticated
        case authenticated(User)
    }

    public private(set) var state: State = .restoring

    private let restoreSessionUseCase: RestoreSessionUseCase
    private let logoutUseCase: LogoutUseCase
    private let logger: AppLogger

    public init(
        restoreSessionUseCase: RestoreSessionUseCase,
        logoutUseCase: LogoutUseCase,
        logger: AppLogger = AppLogger(category: .auth)
    ) {
        self.restoreSessionUseCase = restoreSessionUseCase
        self.logoutUseCase = logoutUseCase
        self.logger = logger
    }

    public func restore() async {
        state = .restoring
        if let session = await restoreSessionUseCase.execute() {
            logger.info("Restored session for \(session.user.username)")
            state = .authenticated(session.user)
        } else {
            state = .unauthenticated
        }
    }

    public func didAuthenticate(_ session: AuthSession) {
        state = .authenticated(session.user)
    }

    public func logout() async {
        await logoutUseCase.execute()
        logger.info("User signed out")
        state = .unauthenticated
    }
}
