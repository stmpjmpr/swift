# 08: Release metadata

**What to build:** The Server SDK is recorded in the release metadata and the whole branch is green, ready for an upstream conversation, without bumping the version.

Spec: `.scratch/server-sdk/spec.md` (Packaging and build).

**Blocked by:** 03 (Signing covers subscribe and presence), 04 (Signed POST publish), 06 (Revoke Token), 07 (DataSync grants, and retiring the test helpers).

**Status:** ready-for-agent

- [ ] `.pubnub.yml` has a changelog entry for the Server SDK and lists `ACCESS-GRANT-TOKEN`, `ACCESS-REVOKE-TOKEN` and `ACCESS-SECRET-KEY-ALL-ACCESS`.
- [ ] No version is bumped in any file.
- [ ] `swiftlint --strict`, `swift build`, `swift test`, and the `PubNub` scheme's tests via `xcodebuild` all pass.
- [ ] `pod lib lint` passes and the pod contains only the Core SDK.
