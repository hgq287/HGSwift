import Foundation
import SwiftUI
import Observation

/// Centralized navigation state with deep-link support.
@Observable
@MainActor
public final class AppRouter {
    public var selectedTab: AppTab = .home
    public var homePath = NavigationPath()

    public init() {}

    public func push(_ route: AppRoute) {
        homePath.append(route)
    }

    public func pop() {
        guard !homePath.isEmpty else { return }
        homePath.removeLast()
    }

    public func popToRoot() {
        homePath = NavigationPath()
    }

    /// Parses simple deep links such as myapp://home or myapp://settings.
    public func handle(url: URL) {
        guard let host = url.host()?.lowercased() else { return }
        switch host {
        case "home":
            selectedTab = .home
        case "settings":
            selectedTab = .settings
        default:
            break
        }
    }
}
