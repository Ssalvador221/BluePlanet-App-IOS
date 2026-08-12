# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project state

BluePlanet iOS is a from-scratch SwiftUI recreation of an existing Android app (BluePlanet-App, Kotlin + Jetpack Compose + Clean Architecture). Core primitives, the DI container, navigation, and the Auth feature (Login, Register, Logout — all fully implemented, including Firebase Auth error mapping) are in place, along with a `Home` placeholder post-login screen and a `Splash` screen (orbit animation + session-restore gate). Feed, Post, and Profile are not yet implemented and should follow the same pattern (see "Architecture" below) when tackled.

## Architecture

MVVM + Clean Architecture organized by feature, mirroring the Android app:

- `Core/` — cross-feature primitives: `UiState<T>` (generic loading/success/error state) and `AppError` (PT-BR user-facing error messages).
- `DI/AppContainer.swift` — hand-wired dependency injection (no framework), injected via SwiftUI `.environment()`.
- `Navigation/` — `AppRoute` (route enum) and `AppNavigationView` (root `NavigationStack`).
- Each feature folder has up to three layers:
  - `Domain/` — protocols and use cases, no Firebase/SwiftUI imports.
  - `Data/` — Firebase SDK implementations of the domain protocols.
  - `Presentation/` — one `@Observable` ViewModel per screen + its SwiftUI View.
  - `Auth/` has all three layers. `Home/` and `Splash/` currently have only a `Presentation/` layer — they're simple enough (a placeholder screen, and a session-restore gate) that they don't need their own `Domain`/`Data`.

## Project structure

- `blueplanet_ios/` — app target source, `@main` entry point in `blueplanet_iosApp.swift` (calls `FirebaseApp.configure()` and injects `AppContainer`)
- `blueplanet_iosTests/` — unit tests using the Swift Testing framework (`import Testing`, `@Test` macro), not XCTest
- `blueplanet_iosUITests/` — UI tests using XCTest/XCUIApplication
- `blueplanet_ios.xcodeproj` — project file, uses Xcode's file-system-synchronized groups (new files under `blueplanet_ios/`/`blueplanet_iosTests/` are picked up automatically, no manual `project.pbxproj` editing needed)

## Firebase setup (required before building)

The app depends on Firebase Auth (SPM package `firebase-ios-sdk`, products `FirebaseCore` + `FirebaseAuth`, already added to the project) and needs a real `GoogleService-Info.plist`, which is gitignored and NOT part of this repo. On a fresh clone:

1. In Firebase Console, open the same Firebase project the Android app uses, add/find the iOS app with bundle ID `blueplanet.blueplanet-ios`, and download `GoogleService-Info.plist`.
2. Drag it into the `blueplanet_ios/` folder in Xcode (target membership: `blueplanet_ios`).

Without this file, the app builds but crashes on launch in `FirebaseApp.configure()`.

## Build, test, run

Scheme: `blueplanet_ios`.

Build:
```
xcodebuild -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' build
```

Run all tests (unit + UI):
```
xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17'
```

Run a single test (Swift Testing target, e.g. `blueplanet_iosTests`):
```
xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:blueplanet_iosTests/blueplanet_iosTests/example
```

Run a single UI test (XCTest target):
```
xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:blueplanet_iosUITests/blueplanet_iosUITests/testExample
```

Adjust `-destination` to a simulator available on this machine (`xcrun simctl list devices` to see options).

## Build settings

- Swift 5.0, iOS deployment target 26.5, device family: iPhone + iPad
- Bundle identifiers: `blueplanet.blueplanet-ios` (app), `blueplanet.blueplanet-iosTests`, `blueplanet.blueplanet-iosUITests`
