import SwiftUI
import Core
import AppShared

@main
struct MultiPlatformAppApp: App {
    @State private var container: DependencyContainer

    init() {
        let config = AppConfig.fromBundle()
        self._container = State(initialValue: DependencyContainer.makeDefault(config: config))
    }

    var body: some Scene {
        WindowGroup {
            RootView(container: container)
                .frame(minWidth: 720, minHeight: 480)
        }
    }
}
