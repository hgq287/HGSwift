# MultiPlatformApp

Multi-platform SwiftUI app for **iOS** and **macOS**, generated from **HGSwift**.

## Requirements

- Xcode 16+ (Swift 6)
- iOS 17.0+ / macOS 14.0+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`

## Getting Started

1. Generate the Xcode project:

```bash
make generate
```

2. Open `MultiPlatformApp.xcodeproj`, select `MultiPlatformApp-iOS` or `MultiPlatformApp-macOS`, and run.

In Debug mode, the app runs in **Mock** environment by default. Sign in with:
- **Username:** `demo`
- **Password:** `password123`

## Running Tests & Mock Backend

```bash
make test           # Unit tests
make mock           # Start stateful local mock server on http://localhost:4010
make contract-test  # Run Swift contract tests against the local mock server
```

See [mocks/README.md](mocks/README.md) for Postman collection import and error scenario headers.

## Project Structure

- `MultiPlatformApp/iOS` and `MultiPlatformApp/macOS` — thin app entry points, assets, and entitlements.
- `Packages/` — local Swift Packages organized by Clean Architecture layers (`Domain`, `Core`, `Data`, `DesignSystem`, `AuthFeature`, `HomeFeature`, `SettingsFeature`, `AppShared`).
- `configs/` — layered `.xcconfig` files for Debug and Release environments.
- `Tests/` — app-level unit test bundles.

## License

Copyright © 2026 Hg Q. All rights reserved.
