# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project state

This is a freshly generated Xcode iOS app (default SwiftUI template). It has no custom features, dependencies, or architecture yet — `ContentView.swift` still contains the placeholder "Hello, world!" view. Treat this as a blank slate: there are no existing conventions to preserve, so establish clean structure as real features are added.

## Project structure

- `blueplanet_ios/` — app target source (SwiftUI, `@main` entry point in `blueplanet_iosApp.swift`)
- `blueplanet_iosTests/` — unit tests using the Swift Testing framework (`import Testing`, `@Test` macro), not XCTest
- `blueplanet_iosUITests/` — UI tests using XCTest/XCUIApplication
- `blueplanet_ios.xcodeproj` — project file (no Swift Package dependencies configured)

## Build, test, run

Scheme: `blueplanet_ios`. No CocoaPods/SPM dependencies are configured.

Build:
```
xcodebuild -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Run all tests (unit + UI):
```
xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 16'
```

Run a single test (Swift Testing target, e.g. `blueplanet_iosTests`):
```
xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:blueplanet_iosTests/blueplanet_iosTests/example
```

Run a single UI test (XCTest target):
```
xcodebuild test -project blueplanet_ios.xcodeproj -scheme blueplanet_ios -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:blueplanet_iosUITests/blueplanet_iosUITests/testExample
```

Adjust `-destination` to a simulator available on this machine (`xcrun simctl list devices` to see options).

## Build settings

- Swift 5.0, iOS deployment target 26.5, device family: iPhone + iPad
- Bundle identifiers: `blueplanet.blueplanet-ios` (app), `blueplanet.blueplanet-iosTests`, `blueplanet.blueplanet-iosUITests`
