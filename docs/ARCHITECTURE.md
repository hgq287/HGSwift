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
│  AppConfig)  │                        │  Protocols,    │
└──────────────┘                        │  Use Cases)    │
                                        └────────────────┘
```

### Dependency Rule
- **Domain** has zero dependencies. It holds plain Swift entities, `AppError`, repository protocols, and use cases.
- **Core** depends only on `Domain`. It provides `AppConfig`, `AppLogger`, and `URLSessionHTTPClient`.
- **Data** depends on `Domain`, `Core`, and `GRDB`. It implements repository protocols, maps DTOs to domain entities, and talks to SQLite and the Keychain.
- **DesignSystem** depends only on `SwiftUI`. It holds semantic colors, spacing, typography, and reusable controls.
- **Features** (`AuthFeature`, `HomeFeature`, `SettingsFeature`) depend on `Domain`, `Core`, and `DesignSystem`. They **never** import `Data`.
- **AppShared** is the composition root. It connects everything together in `DependencyContainer` and provides the single shared `RootView` used by both iOS and macOS targets.

## Dependency Injection

`DependencyContainer` builds the entire dependency graph once at app launch:
- `DependencyContainer.makeDefault(config:)` picks `.mock` or `.live` based on `API_ENVIRONMENT` from `.xcconfig`.
- `DependencyContainer.live(config:)` wires `URLSessionHTTPClient`, `KeychainTokenStore`, and on-disk GRDB `DatabaseManager`.
- `DependencyContainer.mock(config:)` wires `MockAuthRepository`, `MockItemRepository`, and `InMemoryTokenStore` so the app works offline out of the box.
- `DependencyContainer.preview()` uses an in-memory database and zero-delay mocks for fast Xcode Previews.

There are no singletons anywhere in the codebase.

## Navigation & Session State

- `SessionStore` (`@Observable @MainActor`) owns the top-level auth state: `.restoring`, `.unauthenticated`, or `.authenticated(User)`.
- `AppRouter` (`@Observable @MainActor`) owns the active tab (`AppTab`), `NavigationPath`, and deep-link handling (`handle(url:)`).
- Views stay dumb: they pass user actions up to their view model or router callbacks.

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

## Concurrency & Testing Conventions

- All packages compile in **Swift 6** language mode.
- Domain models and errors are `Sendable` value types.
- Storage and stateful mocks are `actor`s.
- View models, `SessionStore`, and `AppRouter` are `@Observable @MainActor`.
- Package tests use **Swift Testing** (`import Testing`) and run with `cd Packages && swift test`.
