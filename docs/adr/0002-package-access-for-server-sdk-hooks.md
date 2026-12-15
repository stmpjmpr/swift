---
status: accepted
---

# `package` access for the hooks the Server SDK needs

The Server SDK needs a few Core SDK internals: a hook that adds a request operator last on every built-in session (REST, subscribe, presence), a `PubNubError` initializer, the default query items, a marker protocol for routers that `AutomaticRetry` never retries (so Grant Token and Revoke Token stay out of automatic retry without a new public `AutomaticRetry.Endpoint` case), and a protocol for an appended operator that can also sign a request synchronously (so file downloads and the URLs `generateFileDownloadURL` returns, which no session operator sees, are signed too). We expose them with Swift's `package` access level (SE-0386, Swift 5.9) rather than `public` or `@_spi`, so they are visible only to modules in this package and the Core SDK's public API is unchanged.

## Considered Options

- **`@_spi(PubNubServer)`**: underscored and unofficial, with no precedent in this repo.
- **Public, general-purpose API**: widens the public surface, which `CODING_STANDARDS.md` discourages for anything consumers don't call themselves.

## Consequences

- Every build system that compiles the Core SDK must pass a package name, or `package` declarations fail to compile. Swift Package Manager does this itself. The `PubNubSDK` and `PubNubServerSDK` Xcode framework targets set `SWIFT_PACKAGE_NAME = PubNubSDK`, and the podspec sets the same value through `pod_target_xcconfig`. Confirmed with Xcode 27.2: `swift build` and `xcodebuild` (macOS, and the iOS, tvOS, watchOS and visionOS simulators) compile with the setting, and `xcodebuild` fails without it. `pod lib lint` was run for iOS and macOS on a copy of the podspec whose deployment targets were raised, because Xcode 27.2 rejects the podspec's own minimums whatever the change. That copy passes with the setting and fails without it. tvOS and watchOS were not linted, because no simulators for them were installed.
- Unit test targets reach `package` declarations through `@testable import` and need no package name. The Xcode test targets don't set one, because it turns the `@retroactive` conformances in the Core SDK's tests into warnings.
