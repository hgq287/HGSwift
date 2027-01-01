import SwiftUI
import Domain
import Core
import DesignSystem
import AuthFeature
import HomeFeature
import SettingsFeature

/// Single shared SwiftUI root view used by both the iOS and macOS app targets.
public struct RootView: View {
    private let container: DependencyContainer
    @State private var loginViewModel: LoginViewModel
    @State private var homeViewModel: HomeViewModel

    public init(container: DependencyContainer) {
        self.container = container
        self._loginViewModel = State(initialValue: container.makeLoginViewModel())
        self._homeViewModel = State(initialValue: container.makeHomeViewModel())
    }

    public var body: some View {
        Group {
            switch container.sessionStore.state {
            case .restoring:
                LoadingView("Starting up...")
            case .unauthenticated:
                LoginView(viewModel: loginViewModel, appName: "MultiPlatformApp")
            case .authenticated(let user):
                authenticatedShell(user: user)
            }
        }
        .environment(\.featureFlags, container.featureFlags)
        .environment(\.analytics, container.analytics)
        .task {
            await container.sessionStore.restore()
        }
        .onOpenURL { url in
            container.router.handle(url: url)
        }
    }

    @ViewBuilder
    private func authenticatedShell(user: User) -> some View {
        @Bindable var router = container.router

        TabView(selection: $router.selectedTab) {
            NavigationStack(path: $router.homePath) {
                HomeView(viewModel: homeViewModel, user: user) { item in
                    router.push(.itemDetail(item))
                }
                .navigationDestination(for: AppRoute.self) { route in
                    switch route {
                    case .itemDetail(let item):
                        let current = homeViewModel.items.first(where: { $0.id == item.id }) ?? item
                        ItemDetailView(item: current) {
                            Task { await homeViewModel.toggleFavorite(for: current) }
                        }
                    }
                }
            }
            .tabItem {
                Label("Home", systemImage: "house")
            }
            .tag(AppTab.home)

            NavigationStack {
                SettingsView(user: user, config: container.config) {
                    Task {
                        router.popToRoot()
                        await container.sessionStore.logout()
                    }
                }
            }
            .tabItem {
                Label("Settings", systemImage: "gearshape")
            }
            .tag(AppTab.settings)
        }
    }
}

#Preview {
    RootView(container: .preview())
}
