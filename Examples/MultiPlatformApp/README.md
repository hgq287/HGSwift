# MultiPlatformApp

Multi-platform SwiftUI app for **iOS** and **macOS**, generated from **HGSwift**.

## Requirements

- Xcode 16+ (Swift 6)
- iOS 17.0+ / macOS 14.0+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`
- Optional for linting: `brew install swiftlint swiftformat`

## Getting Started

1. Generate the Xcode project:

```bash
make generate
```

2. Open `MultiPlatformApp.xcodeproj`, select `MultiPlatformApp-iOS` or `MultiPlatformApp-macOS`, and run.

In Debug mode, the app runs in **Mock** environment by default. Sign in with:
- **Username:** `demo`
- **Password:** `password123`

## Running Tests, Lint & Mock Backend

```bash
make test           # Unit tests
make lint           # SwiftLint + SwiftFormat check
make format         # Auto-format Swift code
make mock           # Start stateful local mock server on http://localhost:4010
make mock-test      # Run Node smoke tests against the mock server
make contract-test  # Run Swift contract tests against a fresh ephemeral mock server
```

See [mocks/README.md](mocks/README.md) for Postman collection import and error scenario headers.

## CI, Feature Flags & Analytics

- **CI:** `.github/workflows/ci.yml` runs linting, Swift package tests, macOS + iOS app tests, and contract tests on GitHub Actions.
- **Feature Flags:** Add typed `FeatureFlag` keys in `Packages/Sources/Core/FeatureFlags/` and read them from `@Environment(\.featureFlags)` or `DependencyContainer.featureFlags`. Local overrides beat remote values, which beat defaults.
- **Analytics:** Track typed `AnalyticsEvent` values through `AnalyticsTracker`. Plug any vendor SDK (such as PostHog or Firebase) into `CompositeAnalyticsTracker` inside `DependencyContainer` without changing feature code.

## Project Structure

- `MultiPlatformApp/iOS` and `MultiPlatformApp/macOS` — thin app entry points, assets, and entitlements.
- `Packages/` — local Swift Packages organized by Clean Architecture layers (`Domain`, `Core`, `Data`, `DesignSystem`, `AuthFeature`, `HomeFeature`, `SettingsFeature`, `AppShared`).
- `configs/` — layered `.xcconfig` files for Debug and Release environments.
- `Tests/` — app-level unit test bundles.

## License

Copyright © 2026 Hg Q. All rights reserved.
