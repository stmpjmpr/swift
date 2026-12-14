# 01: The Server SDK builds everywhere, with `package` access

**What to build:** An empty Server SDK (`PubNubServerSDK` library product and module, depending on the Core SDK) exists and builds through every distribution path, and the Core SDK can share a `package`-access declaration with it. This retires risk 1 from the spec (ADR-0002): if `package` access cannot be made to compile under Xcode and CocoaPods, stop and revisit ADR-0002 before any other ticket starts.

Spec: `.scratch/server-sdk/spec.md`.

**Blocked by:** None (can start immediately).

**Status:** ready-for-agent

- [ ] Swift Package Manager declares a `PubNubServerSDK` library product and target depending on `PubNubSDK`, and a `PubNubServerTests` test target.
- [ ] The Xcode project has a Server SDK framework target with a shared scheme (so Carthage builds it) and a Server SDK unit test target that runs as part of the existing `PubNub` scheme.
- [ ] The Core SDK and Server SDK Xcode targets share a Swift package name, so `package` declarations compile.
- [ ] The podspec compiles only the Core SDK's sources (not the Server SDK's) and passes a package name, so `package` declarations compile under CocoaPods.
- [ ] One `package` declaration in the Core SDK is used from the Server SDK, and this compiles under `swift build`, `xcodebuild` for the `PubNub` scheme, and `pod lib lint`.
- [ ] A placeholder Server SDK unit test runs under both `swift test` and the `PubNub` scheme.
- [ ] Core SDK public API is unchanged.
- [ ] ADR-0002's status is updated to `accepted` (or, if blocked, the finding is recorded in the ADR and the user is told before continuing).
