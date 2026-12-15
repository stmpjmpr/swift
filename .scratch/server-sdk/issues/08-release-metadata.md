# 08: Release metadata

**What to build:** The Server SDK is recorded in the release metadata and the whole branch is green, ready for an upstream conversation, without bumping the version.

Spec: `.scratch/server-sdk/spec.md` (Packaging and build).

**Blocked by:** 03 (Signing covers subscribe and presence), 04 (Signed POST publish), 06 (Revoke Token), 07 (DataSync grants, and retiring the test helpers).

**Status:** ready-for-human

- [x] `.pubnub.yml` has a changelog entry for the Server SDK and lists `ACCESS-GRANT-TOKEN`, `ACCESS-REVOKE-TOKEN` and `ACCESS-SECRET-KEY-ALL-ACCESS`.
- [x] No version is bumped in any file.
- [ ] `swiftlint --strict`, `swift build`, `swift test`, and the `PubNub` scheme's tests via `xcodebuild` all pass.
- [ ] `pod lib lint` passes and the pod contains only the Core SDK.

## Comments

Implemented as far as this environment allows. The two unticked boxes fail for reasons that also hold on the base commit (`master`, `ca096ea`).

- **Release metadata:** `.pubnub.yml` has a changelog entry at the top for `PubNubServerSDK`, `grantToken` and `revokeToken`, and `features.access` lists `ACCESS-GRANT-TOKEN`, `ACCESS-REVOKE-TOKEN` and `ACCESS-SECRET-KEY-ALL-ACCESS`. The entry's `version` is `Unreleased`, so nothing is bumped: the top-level `version`, the tag URLs, the podspec, `MARKETING_VERSION` and `Constants.swift` all still say 11.2.2.
- **Lint:** `swiftlint --strict` passes repo-wide with no violations. The long URL literals in `RequestSignerTests` are split into concatenations, and their values and expected Signatures are unchanged.
- **Non-UTF-8 bodies:** `RequestSigner` no longer decodes signed bodies with `String(decoding:as:)`, which silently replaced invalid bytes. A signed body (POST, PATCH or PUT, other than `/publish`) is now decoded strictly. Valid UTF-8 is signed byte for byte as before, including a leading byte order mark, which `String(data:encoding:)` would strip. A body that isn't valid UTF-8 fails with `.requestMutatorFailure` before it is sent, because the spec defines the Signature over the body as UTF-8 text, and a Signature over repaired text would fail with 403 anyway. Publish is still signed without its body, so a gzip-compressed publish is unaffected. The SDK only sends JSON on signed paths, and file uploads go through the file session, which isn't signed. 3 new tests: a byte order mark body (expected value computed in Python), a non-UTF-8 body throwing, and a non-UTF-8 POST `/publish` matching the existing POST `/publish` vector.
- **Checks:**
  - `swift build` passes.
  - `xcodebuild test -scheme PubNub` on macOS passes: 962 Core and 66 Server SDK tests.
  - `swift test`: all 66 `PubNubServerTests` pass. 326 Core `PubNubTests` cases fail because their JSON fixtures aren't found, and the same 326 cases fail on the merge-base. That's why the third box is unticked.
- **`pod lib lint` (fourth box unticked):**
  - The real podspec fails under Xcode 27.2: iOS 13.0 and macOS 10.15 are below the supported minimums (15.0 and 12.0). This was run as `pod lib lint PubNubSwift.podspec --platforms=ios,macos --skip-tests` with CocoaPods 1.17.0.
  - A copy with iOS 15.0 and macOS 12.0 fails on 29 warnings, all deprecation and `Sendable` warnings in the Core SDK. The base commit's podspec, with the same targets raised, gives the same 29 warnings. With `--allow-warnings`, the raised copy passes for iOS and macOS.
  - The pod contains only the Core SDK: `source_files` is `Sources/PubNub/**/*.swift`, and nothing under `Sources/PubNub` refers to the Server SDK.
  - tvOS and watchOS were not linted.
- **Integration tests:** on 2026-12-15, all 9 `PubNubServerIntegrationTests` passed with `xcodebuild test` (`PubNubIntegration` scheme, macOS, Xcode 27.2) against a testing keyset with Access Manager and Token revoke on, so Signatures are enforced. The keyset also has Storage & Playback with delete-from-history and Presence on, because the tests' cleanup deletes the channel's history. See ticket 04 for details. The rest of the integration suite wasn't run.
- **Open decisions:**
  - The release bot normally writes changelog entries from the PR body. At release time, either fold this `Unreleased` entry into the bot's entry or give it the release version. The `pubnub-yml` validator (`client-engineering-deployment-tools`) couldn't be read from here, so it's unknown whether it accepts a non-numeric `version`.
  - A human should decide whether `pod lib lint` needs `--allow-warnings` or a raised minimum, then rerun it on a toolchain that accepts the real podspec.
