# HGSwift

**HGSwift** is a clean, ready-to-use SwiftUI project template for **iOS** and **macOS**. It gives you a solid Clean Architecture setup out of the box, with local Swift Packages, shared cross-platform UI, Swift 6 concurrency, CI/linting, feature flags, analytics, and XcodeGen project generation.

## What You Get

- **Clean Architecture with strict module boundaries** — `Domain`, `Core`, `Data`, `DesignSystem`, feature modules, and `AppShared` live in local Swift Packages.
- **One shared UI for iOS and macOS** — thin app targets share the same SwiftUI views, view models, and navigation router.
- **Modern Swift 6 foundation** — `@Observable`, `@MainActor`, `Sendable` models, actor-isolated storage, and zero singletons.
- **Built-in starter features** — Sign In / Sign Up, session restore, Keychain token storage, async/await `URLSession` HTTP client with 401 token refresh, GRDB SQLite cache, item list/detail flow, and Settings.
- **Feature flags & analytics** — typed `FeatureFlag` keys with layered precedence (local overrides > remote > defaults) and an `AnalyticsTracker` protocol with a built-in privacy filter.
- **CI, linting & drift checks** — GitHub Actions workflow, `.swiftlint.yml`, `.swiftformat`, pinned `Package.resolved`, and a script that verifies `Examples/MultiPlatformApp` stays in sync with `Template/`.
- **Works offline right away** — Debug builds default to a realistic stateful mock layer so you can run the app immediately without a backend.
- **Fast unit tests** — run `swift test` across all packages in seconds using Swift Testing.

## Repository Layout

```
HGSwift/
├── .github/workflows/ci.yml # CI for lint, drift check, unit, app, and contract tests
├── .swiftlint.yml           # Shared SwiftLint rules
├── .swiftformat             # Shared SwiftFormat rules
├── installer.swift          # Creates a new project from Template/
├── Makefile                 # Setup, install, lint, sync, test, and mock commands
├── scripts/
│   └── sync-example.sh      # Syncs and checks Examples/MultiPlatformApp against Template/
├── CHANGELOG.md
├── docs/
│   └── ARCHITECTURE.md      # Detailed guide to layers, DI, flags, analytics, and CI
├── Examples/
│   └── MultiPlatformApp/    # Working example generated from Template/
└── Template/
    ├── .github/workflows/   # CI workflow copied into every new project
    ├── .swiftlint.yml
    ├── .swiftformat
    ├── project.yml          # XcodeGen specification (iOS + macOS targets)
    ├── configs/             # Layered .xcconfig files (Base, Debug, Release)
    ├── TPLProjectName/      # Thin iOS and macOS app entry points & assets
    ├── Tests/               # App-level smoke tests
    ├── mocks/               # OpenAPI 3.1 spec, Postman collection, local mock server
    └── Packages/            # Local Swift Packages (Clean Architecture layers)
        ├── Package.swift
        ├── Package.resolved
        ├── Sources/
        │   ├── Domain/          # Entities, errors, repository protocols, use cases
        │   ├── Core/            # AppConfig, AppLogger, HTTPClient, FeatureFlags, Analytics
        │   ├── Data/            # DTOs, GRDB DatabaseManager, Keychain, repositories
        │   ├── DesignSystem/    # Color/spacing/font tokens & reusable views
        │   ├── AuthFeature/     # LoginView & LoginViewModel
        │   ├── HomeFeature/     # HomeView, ItemDetailView & HomeViewModel
        │   ├── SettingsFeature/ # SettingsView
        │   └── AppShared/       # DependencyContainer, SessionStore, AppRouter, RootView
        └── Tests/
            ├── DomainTests/
            ├── CoreTests/
            ├── DataTests/
            └── FeaturesTests/
```

## Requirements

- Xcode 16+ (Swift 6)
- iOS 17.0+ / macOS 14.0+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen), [SwiftLint](https://github.com/realm/SwiftLint), and [SwiftFormat](https://github.com/nicklockwood/SwiftFormat): `make setup`

## Quick Start

### 1. Create a new project

Interactive mode:

```bash
make install
```

Or pass options directly:

```bash
swift installer.swift \
  --name MyApp \
  --bundle-id com.example.MyApp \
  --author "Hg Q" \
  --org "MyOrg" \
  --output Out
```

### 2. Open and run

```bash
cd Out/MyApp
xcodegen generate
open MyApp.xcodeproj
```

Pick either the `MyApp-iOS` or `MyApp-macOS` scheme and run. In Debug mode, the app starts in **Mock** mode with a demo account (`demo` / `password123`).

### 3. Run tests, lint, and drift checks

```bash
make test           # Run Swift package unit tests
make lint           # Run SwiftLint and SwiftFormat in check mode
make format         # Auto-format Swift files with SwiftFormat
make check-example  # Check that Examples/MultiPlatformApp matches Template/
make sync-example   # Regenerate Examples/MultiPlatformApp from Template/
```

## Mock Backend & Postman

Every project includes a realistic mock backend in `mocks/`:
- `mocks/openapi.yaml` — OpenAPI 3.1 spec aligned with the Swift DTOs.
- `mocks/postman/` — Postman Collection v2.1 (with saved success & error examples) and 5 environment files.
- `mocks/server/server.mjs` — Stateful zero-dependency Node.js mock server (defaults to `http://localhost:4010`, configurable with `PORT`).

```bash
make mock           # Start local mock server on port 4010
make mock-test      # Run Node smoke tests against the mock server
make contract-test  # Run Swift contract tests against a fresh ephemeral mock server
```

See [Template/mocks/README.md](Template/mocks/README.md) for Postman import and error-simulation details.

## Adding a New Feature

1. Add entities, repository protocols, and use cases to `Packages/Sources/Domain`.
2. Add DTOs and repository implementations to `Packages/Sources/Data`.
3. Create a new target in `Packages/Package.swift` (for example `ProfileFeature`) that depends on `Domain`, `Core`, and `DesignSystem` — never on `Data`.
4. Wire the new use cases, feature flags, analytics, and view model factory inside `AppShared/DI/DependencyContainer.swift` and add a route in `AppRouter.swift`.
5. Run `make sync-example` so `Examples/MultiPlatformApp` stays in sync with `Template/`.

For a full walkthrough of the design decisions, see [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## License

MIT License — see [LICENSE](LICENSE).
