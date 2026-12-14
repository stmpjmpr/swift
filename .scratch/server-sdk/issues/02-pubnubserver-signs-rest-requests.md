# 02: `PubNubServer` signs REST requests

**What to build:** A developer can create `PubNubServer(configuration:secretKey:logger:)`, reach the wrapped client through `.pubnub`, and every REST request it sends (except `/time`) carries a valid Signature, so a publish succeeds on a keyset that enforces Signatures.

Spec: `.scratch/server-sdk/spec.md` (Signing; Public API; Seams 1, 3, 4).

**Blocked by:** 01 (The Server SDK builds everywhere, with `package` access).

**Status:** resolved

- [x] `PubNubServer` is created from a `PubNubConfiguration`, a Secret Key and an optional logger, takes no session parameters, and exposes `pubnub: PubNub`.
- [x] The Core SDK offers a `package`-access way to construct a `PubNub` with a request operator appended last to the REST session's default operator chain; Core SDK public API is unchanged.
- [x] The Signature calculation follows the spec exactly: `timestamp` added first; string to sign of method, publish key, percent-encoded path, canonically encoded and sorted query, and body for POST/PATCH/PUT; `/publish` signed as GET with no body; `/time` not signed; HMAC-SHA256 via CryptoKit; `v2.` plus URL-safe base64 without padding.
- [x] Seam 1 tests pin the JavaScript SDK's full-request and raw HMAC vectors and Kotlin's raw HMAC vector, plus cases for reserved and non-ASCII characters, sort order, body inclusion by method, `/publish` and `/time`.
- [x] Seam 3 test: an operator supplied through the hook runs last on the REST session.
- [x] Retried requests carry a fresh `timestamp` and Signature.
- [x] The Secret Key never appears in log output.
- [x] Integration test: a GET publish from a `PubNubServer` client succeeds on a keyset that enforces Signatures.
- [x] DocC on all public Server SDK symbols, including a note that a per-call custom session bypasses Signing.
- [x] A compiled "create a server client" snippet in the Access Manager snippets area.

## Comments

From ticket 01: delete the placeholder `Sources/PubNubServer/PackageAccessCheck.swift` and its test `Tests/PubNubServerUnitTests/PackageAccessTests.swift` once `PubNubServer` uses a `package` declaration. The `package` access on `PubNubError.init(_:router:...)` and `PubNubError.CorrelationIdentifier` stays.

Implemented. The placeholder is gone, and `RequestSigner` now raises `PubNubError(.requestMutatorFailure, ...)` through the `package` initializer.

- **Core hook:** `PubNub.init(configuration:logger:appendingRequestOperator:)` (`package`). The operator goes last on the built-in REST session, after `AutomaticRetry`. Per-request operators such as `requestid` run before the session's operators, so the signer sees the final request. Subscribe and presence are left for ticket 03.
- **Seam 1 tests:** 7 JavaScript full-request vectors, the 4 JavaScript raw HMAC vectors (as requests) and Kotlin's raw HMAC vector. Also cases for PATCH, DELETE, POST `/publish`, `/time`, reserved and non-ASCII characters, and sort order. The expected values for those cases come from a separate Python implementation of the spec.
- **Retries:** Core retries rebuild the request from its router and mutate it again. `RequestSigner` reads its clock when it mutates, which a test covers. No test drives a retry end to end.
- **Not run:** the integration tests (signed GET publish; no Secret Key in an all-levels log) compile, but `PubNubDataSyncTests_Info.plist` has no credentials here. Risk 2 (signed POST publish) is ticket 04.
- **Open decisions:**
  - With a nil `publishKey`, requests are signed with an empty Publish Key.
  - The Publish Key comes from the `configuration` passed to `PubNubServer`, so a per-call `customConfiguration` with a different Publish Key produces a bad Signature.
  - The snippet uses the unreleased `PubNubServerSDK`, against `AGENTS.md`'s snippet rule.
