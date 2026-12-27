import Foundation
import Domain

/// Top-level tabs available after sign-in.
public enum AppTab: Hashable, Sendable {
    case home
    case settings
}

/// Typed navigation destinations pushed onto a NavigationStack.
public enum AppRoute: Hashable, Sendable {
    case itemDetail(Item)
}
