# 06: Revoke Token

**What to build:** A developer calls `revokeToken` on a `PubNubServer` client with a previously granted Token and is told when it has been invalidated.

Spec: `.scratch/server-sdk/spec.md` (Revoke Token request; Seams 2, 4).

**Blocked by:** 05 (Grant Token for channels, channel groups and User IDs).

**Status:** resolved

- [x] `revokeToken` takes the Token and the standard per-call request configuration and completes with `Result<Void, Error>`.
- [x] The request is `DELETE /v3/pam/{subscribeKey}/grant/{token}` with the Token percent-encoded using the canonical Access Manager encoding, no body, and no `auth`.
- [x] An empty Token fails before any network call with `.missingRequiredParameter` and a specific message.
- [x] Service errors surface as `PubNubError`. No automatic retry.
- [x] Seam 2 tests cover path, method, Token encoding (including reserved characters) and the empty-Token error.
- [x] Integration test: grant a Token, revoke it, and the revoke completes successfully.
- [x] DocC on the new public API and a compiled revoke snippet.

## Comments

Implemented in `Sources/PubNubServer/RevokeToken/`.

- **API:** `PubNubServer.revokeToken(_:custom:completion:)`. The completion is `((Result<Void, Error>) -> Void)?` with no default, matching Core's `Void`-result calls such as `deleteMessageHistory`. Success uses `GenericServiceResponseDecoder`.
- **Encoding:** the canonical Access Manager encoding moved out of `RequestSigner` into `String.accessManagerEncoded` (`Signing/AccessManagerEncoding.swift`), used by both. Core's `asURL` sets `URLComponents.path`, which would encode the Token's `%` a second time, so `RevokeTokenRouter` overrides `asURL`: a private `GrantPathRouter` builds the URL up to `/grant` through Core (scheme, origin, port, query encoding), then the encoded Token is appended to `percentEncodedPath`. `path` returns the path as sent. No Core change.
- **Validation:** keys first, then `validationErrorDetail` "Revoke Token requires a non-empty Token" (`.missingRequiredParameter`). `pamVersion = .none` and `requestOperator: nil`, as in 05; session-level `automaticRetry` still applied, as noted in 05; fixed in review, see 05.
- **Tests:** 8 router tests (method, path, no body, query items without `auth`, reserved and non-ASCII characters, empty Token, missing subscribe key, success and 403 decoding) and 1 public-API test (empty Token fails on the per-call `responseQueue`). The expected encoding comes from the spec's rule, not the code.
- **Integration:** `test_RevokeToken_WithGrantedToken_CompletesSuccessfully` grants and then revokes. The grant test from 05 now revokes its Token in a `defer`.
- **Not run:** the integration tests. They compile (`xcodebuild build-for-testing -scheme PubNubIntegration`), but `PubNubDataSyncTests_Info.plist` has no credentials here. Per PubNub's docs, Token revocation is off by default and must be enabled on the test keyset, or both tests fail.
- **DocC:** states that revocation is off by default, that it can take up to a minute to take effect, and that requests with a revoked Token fail with `.forbidden`. All three come from PubNub's public Access Manager docs.
- **Lint:** the new and changed files pass `swiftlint --strict`, except for an existing `optional_data_string_conversion` violation on `RequestSigner.swift:106` (`String(decoding:as:)` in `signedBody`). It wasn't introduced here and is left alone, because fixing it would change how bodies are signed.
- **Open decisions:** the completion is optional, while `grantToken`'s isn't. The snippet uses the unreleased `PubNubServerSDK`, as in 02 and 05.
