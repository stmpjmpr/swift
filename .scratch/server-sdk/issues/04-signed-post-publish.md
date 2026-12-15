# 04: Signed POST publish

**What to build:** A compressed (POST) publish from a `PubNubServer` client succeeds on a keyset that enforces Signatures. This retires risk 2 from the spec.

Spec: `.scratch/server-sdk/spec.md` (Signing; Risks to retire first).

**Blocked by:** 02 (`PubNubServer` signs REST requests).

**Status:** resolved

- [x] Integration test: a compressed publish from a `PubNubServer` client succeeds on a Signature-enforcing keyset.
- [x] Not needed: the service accepts the rule. If the "`/publish` is signed as GET with no body" rule is rejected by the service, switch POST publish to the v1 format (subscribe key, publish key, path, query; no method, no body, no `v2.` prefix, padding kept), add a pinned Seam 1 test for it, and update the spec's Signing section to record the change.
- [x] Seam 1 tests reflect whichever rule the service accepts.

## Comments

Implemented as far as this environment allows. No production code changed: the "`/publish` is signed as GET with no body" rule from ticket 02 is kept.

- **Seam 1 tests:** besides the existing POST `/publish` vector, a POST `/publish` with a different body and a GET `/publish` without a body produce the same Signature, and a compressed publish with `meta`, `store`, `ttl` and a percent-encoded channel is signed as GET with no body. The expected values come from a separate Python implementation of the spec. With the `/publish` rule removed, the three POST tests fail.
- **Integration test:** `PubNubServerIntegrationTests.test_CompressedPublish_FromServerClientOnSignatureEnforcingKeyset_ReturnsTimetoken` publishes with `shouldCompress: true`. It builds with `xcodebuild build-for-testing` (`PubNubIntegration` scheme) but has not run: `PubNubDataSyncTests_Info.plist` has no credentials here.
- **To retire risk 2 (human):**
  1. Fill `PubNubSecretKey`, `PubNubPublishKey` and `PubNubSubscribeKey` in `PubNub.xcodeproj/PubNubDataSyncTests_Info.plist` for a keyset with Access Manager on, so Signatures are enforced. Do not commit them.
  2. Run `xcodebuild test -project PubNub.xcodeproj -scheme PubNubIntegration -destination 'platform=macOS' -only-testing:PubNubIntegration/PubNubServerIntegrationTests MACOSX_DEPLOYMENT_TARGET=12.0`. Running the GET publish test in the same run shows that the keyset and Signing work.
  3. If the compressed publish passes, tick the first and third boxes, mark the second not needed, and set the status to `resolved`.
  4. If it fails with `.forbidden` while the GET publish passes, the service rejects the rule. In `RequestSigner.signed(_:timestamp:)`, sign POST `/publish` in the v1 format instead: subscribe key, publish key, path and query, with no method, no body and no `v2.` prefix, and with base64 padding kept. Check the exact separators against the Kotlin SDK. Then replace the three POST `/publish` Seam 1 vectors with values computed independently for v1, add a pinned v1 test, and update the spec's Signing section.
- **Open decision:** the spec does not say whether the v1 fallback applies only to POST `/publish` or to all `/publish` requests. The GET publish is signed the JavaScript way, which ticket 02's integration test covers (also not yet run), so the fallback should probably apply only to POST.

Resolved on 2026-12-15. All 9 `PubNubServerIntegrationTests` passed with `xcodebuild test` (`PubNubIntegration` scheme, macOS, Xcode 27.2) against a testing keyset with Access Manager and Token revoke on, so Signatures are enforced. The keyset also has Storage & Playback with delete-from-history and Presence on, because the publish tests' cleanup deletes the channel's history.

- The compressed (POST) publish and the GET publish both returned a Timetoken, so the service accepts POST `/publish` signed as GET with no body. Risk 2 is retired and the v1 fallback isn't needed, so `RequestSigner` and the Seam 1 vectors are unchanged, as is the spec's Signing section.
- The run also covered the other tickets' integration tests that hadn't run before: ticket 02's GET publish, ticket 03's subscribe, heartbeat and leave, tickets 05 and 07's Grant Token, and ticket 06's Revoke Token. All passed, and the run's log contains no Secret Key.
- The open decision above (v1 fallback for POST only, or for all `/publish`) no longer applies.
