# Architecture Guide

HGSwift follows **Clean Architecture** enforced by **local Swift Packages**. Because SwiftPM checks module imports at compile time, the dependency rules cannot be broken by accident.

## Layer Overview

```
┌────────────────────────────────────────────────────────┐
│              iOS App  /  macOS App  (Thin)             │
└──────────────────────────┬─────────────────────────────┘
                           ▼
┌────────────────────────────────────────────────────────┐
│         AppShared (DI Container, Router, RootView)     │
└──────┬───────────────────┬─────────────────────┬───────┘
       ▼                   ▼                     ▼
┌──────────────┐   ┌───────────────┐    ┌────────────────┐
│   Features   │   │  DesignSystem │    │      Data      │
│ (Auth, Home, │   │ (Tokens, UI)  │    │ (DTOs, GRDB,   │
│  Settings)   │   └───────────────┘    │  Keychain)     │
└──────┬───────┘                        └───────┬────────┘
       │                                        │
       ▼                                        ▼
┌──────────────┐                        ┌────────────────┐
│     Core     │───────────────────────▶│     Domain     │
│ (HTTP, Logs, │                        │ (Entities,     │
│  Flags,      │                        │  Protocols,    │
│  Analytics)  │                        │  Use Cases)    │
└──────────────┘                        └────────────────┘
```

### Dependency Rule
- **Domain** has zero dependencies. It holds plain Swift entities, `AppError`, repository protocols, and use cases.
- **Core** depends only on `Domain`. It provides `AppConfig`, `AppLogger`, `URLSessionHTTPClient`, `FeatureFlagStore`, and `AnalyticsTracker`.
- **Data** depends on `Domain`, `Core`, and `GRDB`. It implements repository protocols, maps DTOs to domain entities, and talks to SQLite and the Keychain.
- **DesignSystem** depends only on `SwiftUI`. It holds semantic colors, spacing, typography, and reusable controls.
- **Features** (`AuthFeature`, `HomeFeature`, `SettingsFeature`) depend on `Domain`, `Core`, and `DesignSystem`. They **never** import `Data`.
- **AppShared** is the composition root. It connects everything together in `DependencyContainer` and provides the single shared `RootView` used by both iOS and macOS targets.

## Dependency Injection

`DependencyContainer` builds the entire dependency graph once at app launch:
- `DependencyContainer.makeDefault(config:)` picks `.mock` or `.live` based on `API_ENVIRONMENT` from `.xcconfig`.
- `DependencyContainer.live(config:)` wires `URLSessionHTTPClient`, `KeychainTokenStore`, on-disk GRDB `DatabaseManager`, `FeatureFlagStore`, and `CompositeAnalyticsTracker`.
- `DependencyContainer.mock(config:)` wires `MockAuthRepository`, `MockItemRepository`, and `InMemoryTokenStore` so the app works offline out of the box.
- `DependencyContainer.preview()` uses an in-memory database, in-memory flag overrides, `NoOpAnalyticsTracker`, and zero-delay mocks for fast Xcode Previews.

There are no singletons anywhere in the codebase.

## Navigation & Session State

- `SessionStore` (`@Observable @MainActor`) owns the top-level auth state: `.restoring`, `.unauthenticated`, or `.authenticated(User)`.
- `AppRouter` (`@Observable @MainActor`) owns the active tab (`AppTab`), `NavigationPath`, and deep-link handling (`handle(url:)`).
- Views stay dumb: they pass user actions up to their view model or router callbacks.

## Feature Flags

Feature flags live in `Core/FeatureFlags/` with zero third-party SDK dependencies:
- **Typed keys:** Define flags as static `FeatureFlag` values (such as `.showItemCategories`) with a built-in default and description.
- **Layered precedence:** `FeatureFlagStore` resolves values in order:
  1. **Local override** (`FeatureFlagOverrideStore` — `UserDefaultsFeatureFlagOverrideStore` in app runs, `InMemoryFeatureFlagOverrideStore` in tests/previews).
  2. **Remote provider** (`FeatureFlagProvider` — plug in LaunchDarkly, Firebase Remote Config, or your own API).
  3. **Built-in default** (`flag.defaultValue`).
- **SwiftUI integration:** `RootView` injects `container.featureFlags` via `.environment(\.featureFlags, ...)`. Because `FeatureFlagStore` is `@Observable`, changing an override updates views immediately (ready for a future Debug menu).

## Analytics

Analytics lives in `Core/Analytics/` behind the `AnalyticsTracker` protocol:
- **Typed events:** `AnalyticsEvent` carries a name and string properties, with static helpers like `.loginSucceeded(method:)`, `.loginFailed(method:reason:)`, and `.itemAdded(category:)`.
- **Privacy filter:** `AnalyticsPrivacyFilter` automatically strips sensitive keys (such as `token`, `password`, `email`, `secret`, `api_key`, `authorization`) before events reach any tracker.
- **Composable backends:** `CompositeAnalyticsTracker` sanitizes events once and fans them out to any list of trackers (`ConsoleAnalyticsTracker` by default, plus any vendor SDK you add in `DependencyContainer`). Previews and tests use `NoOpAnalyticsTracker`.
- **Clean boundaries:** Features depend only on the `AnalyticsTracker` protocol, never on a concrete analytics vendor.

## Networking

`URLSessionHTTPClient` is built on standard `URLSession` with async/await:
- Endpoints are typed structs (`Endpoint`) with HTTP method, path, query items, headers, body, and `requiresAuth`.
- JSON uses `snake_case` keys and ISO-8601 dates by default.
- Authenticated requests attach a `Bearer` token from `AuthTokenProvider`.
- On HTTP `401`, the client refreshes the token once and retries the request automatically.
- HTTP status codes and network failures are mapped to `AppError` with clear user-facing messages.

## Storage

- **SQLite (GRDB):** `DatabaseManager` is an `actor` behind the `DatabaseManaging` protocol. Migrations are versioned (`v1_create_users`, `v2_create_items`) and never wipe data on schema changes. Tests and previews use `DatabaseManager(inMemory: true)`.
- **Tokens (Keychain):** `KeychainTokenStore` is an `actor` behind `TokenStore`. Tests and mock mode swap in `InMemoryTokenStore`.

## Configuration & Environments

Build settings live in `configs/`:
- `Base.xcconfig` — shared Swift version, marketing version, API namespace, and database name.
- `Debug.xcconfig` — sets `API_ENVIRONMENT = mock` and local mock URL (`http://localhost:4010`).
- `Release.xcconfig` — sets `API_ENVIRONMENT = prod` and production API URL.
- Platform configs (`Base-iOS.xcconfig`, `Base-macOS.xcconfig`) and per-target configs layer cleanly on top.

`AppConfig.fromBundle()` reads these values from `Info.plist` with safe fallbacks and zero force-unwraps.

## CI, Linting & Template Drift Check

- **GitHub Actions (`.github/workflows/ci.yml`):** Runs four jobs on macOS: linting + example drift check, Swift package unit tests, XcodeGen + macOS/iOS Simulator app tests, and mock/contract tests on an ephemeral port. Generated projects get their own `.github/workflows/ci.yml`.
- **Lint & Format:** Shared `.swiftlint.yml` and `.swiftformat` configs power `make lint` and `make format`.
- **Drift check:** `scripts/sync-example.sh` renders `Template/` through the same rules as `installer.swift` and diffs it against `Examples/MultiPlatformApp`. Run `make check-example` to verify or `make sync-example` to update.

## Concurrency & Testing Conventions

- All packages compile in **Swift 6** language mode.
- Domain models and errors are `Sendable` value types.
- Storage and stateful mocks are `actor`s.
- View models, `SessionStore`, `AppRouter`, and `FeatureFlagStore` are `@Observable @MainActor`.
- Package tests use **Swift Testing** (`import Testing`) and run with `cd Packages && swift test`.
