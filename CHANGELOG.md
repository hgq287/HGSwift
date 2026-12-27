# Changelog

All notable changes to this project will be documented in this file.

## [2.1.0] - 2026-12-26
### Added
- OpenAPI 3.1 specification (`mocks/openapi.yaml`) aligned with Swift DTOs and `/api/v1` routes.
- Postman Collection v2.1 (`HGSwift-API-v1.postman_collection.json`) with saved success/error examples, token scripts, and 5 environment files.
- Zero-dependency stateful Node.js local mock server (`mocks/server/server.mjs`) with JWT auth, refresh token rotation, items CRUD/pagination, and scenario headers (`x-mock-response-code`, `x-mock-response-name`, `x-mock-delay`).
- Live Swift contract tests (`ContractTests.swift`) verifying `URLSessionHTTPClient`, `RemoteAuthRepository`, `RemoteItemRepository`, 401 refresh retry, and error mapping against the local mock server.
- `NSAllowsLocalNetworking` in iOS and macOS `Info.plist` for seamless `localhost` mock connections.

## [2.0.0] - 2026-12-26
### Changed
- Refactored template into Clean Architecture using local Swift Packages (`Domain`, `Core`, `Data`, `DesignSystem`, `AuthFeature`, `HomeFeature`, `SettingsFeature`, `AppShared`).
- Replaced duplicated iOS and macOS app code with a single shared SwiftUI `AppShared` layer and thin platform targets.
- Upgraded to Swift 6 concurrency (`@Observable`, `@MainActor`, `Sendable`, actor-based `DatabaseManager` and `KeychainTokenStore`).
- Replaced legacy Alamofire/AFNetworking stubs with an async/await `URLSessionHTTPClient` supporting typed endpoints, `snake_case` JSON, and automatic 401 token refresh.
- Replaced hardcoded auth booleans with full session management, use cases, Keychain token storage, and realistic stateful mocks.
- Fixed iOS config keys, iOS test platform target, Core Release bundle ID, unsafe force-unwraps, and broken SwiftUI previews.
- Updated `installer.swift` to support CLI flags, input validation, and automatic XcodeGen execution.
- Removed unrelated `ml_service` Python files, stale `Samples/HGSample`, and dead Carthage/Travis/CocoaPods leftovers.
- Rewrote documentation in simple, natural English and added `docs/ARCHITECTURE.md`.

## [1.0.1] - 2025-04-22
### Changed
- Updated `Template` to use `SwiftUI`.
- Removed `CLT_GenericTemplate` and `macOS_GenericTemplate` templates.

## [0.0.1] - 2019-09-03
### Added
- Initial project template for iOS and macOS, Makefile, LICENSE, README, and `installer.swift`.
