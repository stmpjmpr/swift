# 01: The Server SDK builds everywhere, with `package` access

**What to build:** An empty Server SDK (`PubNubServerSDK` library product and module, depending on the Core SDK) exists and builds through every distribution path, and the Core SDK can share a `package`-access declaration with it. This retires risk 1 from the spec (ADR-0002): if `package` access cannot be made to compile under Xcode and CocoaPods, stop and revisit ADR-0002 before any other ticket starts.

Spec: `.scratch/server-sdk/spec.md`.

**Blocked by:** None (can start immediately).

**Status:** resolved

- [x] Swift Package Manager declares a `PubNubServerSDK` library product and target depending on `PubNubSDK`, and a `PubNubServerTests` test target.
- [x] The Xcode project has a Server SDK framework target with a shared scheme (so Carthage builds it) and a Server SDK unit test target that runs as part of the existing `PubNub` scheme.
- [x] The Core SDK and Server SDK Xcode targets share a Swift package name, so `package` declarations compile.
- [x] The podspec compiles only the Core SDK's sources (not the Server SDK's) and passes a package name, so `package` declarations compile under CocoaPods.
- [x] One `package` declaration in the Core SDK is used from the Server SDK, and this compiles under `swift build`, `xcodebuild` for the `PubNub` scheme, and `pod lib lint`.
- [x] A placeholder Server SDK unit test runs under both `swift test` and the `PubNub` scheme.
- [x] Core SDK public API is unchanged.
- [x] ADR-0002's status is updated to `accepted` (or, if blocked, the finding is recorded in the ADR and the user is told before continuing).

## Comments

Implemented. `package` access works on every build system; ADR-0002 is `accepted`.

- The shared package name is `SWIFT_PACKAGE_NAME = PubNubSDK` on the `PubNubSDK` and `PubNubServerSDK` Xcode targets, and in the podspec's `pod_target_xcconfig`. Builds fail without it under both Xcode and CocoaPods.
- The `package` declaration is `PubNubError.init(_:router:coorelation:underlying:additional:affected:)`, plus `PubNubError.CorrelationIdentifier`, which its signature needs. Both were internal. List both widenings in the PR description (CODING_STANDARDS.md).
- The Server SDK uses it through `Sources/PubNubServer/PackageAccessCheck.swift`, a placeholder tested by `Tests/PubNubServerUnitTests/PackageAccessTests.swift`. Delete both once a real Server SDK type uses a `package` declaration (ticket 02).
- Verified locally with Xcode 27.2:
  - `swift build` passes.
  - `swift test --filter PubNubServerTests` passes.
  - The `PubNub` scheme's tests pass on macOS (958 Core tests and 1 Server test).
  - The `PubNubServerSDK` scheme builds for macOS and the iOS, tvOS, watchOS and visionOS simulators.
  - `swift package diagnose-api-breaking-changes HEAD --products PubNubSDK` reports no breaking changes.
- Not verified:
  - Carthage itself was never run.
  - Device builds fail on ad-hoc signing for the Core target too.
  - `pod lib lint` passes only on a copy with raised deployment targets, for iOS and macOS. The real podspec's minimums are rejected by Xcode 27, whatever the change.
  - tvOS and watchOS lint was not run, because no simulators for them were installed.
  - SwiftLint was not run, because it is not installed.
- Not caused by this ticket: under `swift test`, 326 Core `PubNubTests` cases can't find their JSON fixtures, and the same cases fail on the unmodified base commit.
