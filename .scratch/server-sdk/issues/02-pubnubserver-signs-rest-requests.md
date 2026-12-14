# 02: `PubNubServer` signs REST requests

**What to build:** A developer can create `PubNubServer(configuration:secretKey:logger:)`, reach the wrapped client through `.pubnub`, and every REST request it sends (except `/time`) carries a valid Signature, so a publish succeeds on a keyset that enforces Signatures.

Spec: `.scratch/server-sdk/spec.md` (Signing; Public API; Seams 1, 3, 4).

**Blocked by:** 01 (The Server SDK builds everywhere, with `package` access).

**Status:** ready-for-agent

- [ ] `PubNubServer` is created from a `PubNubConfiguration`, a Secret Key and an optional logger, takes no session parameters, and exposes `pubnub: PubNub`.
- [ ] The Core SDK offers a `package`-access way to construct a `PubNub` with a request operator appended last to the REST session's default operator chain; Core SDK public API is unchanged.
- [ ] The Signature calculation follows the spec exactly: `timestamp` added first; string to sign of method, publish key, percent-encoded path, canonically encoded and sorted query, and body for POST/PATCH/PUT; `/publish` signed as GET with no body; `/time` not signed; HMAC-SHA256 via CryptoKit; `v2.` plus URL-safe base64 without padding.
- [ ] Seam 1 tests pin the JavaScript SDK's full-request and raw HMAC vectors and Kotlin's raw HMAC vector, plus cases for reserved and non-ASCII characters, sort order, body inclusion by method, `/publish` and `/time`.
- [ ] Seam 3 test: an operator supplied through the hook runs last on the REST session.
- [ ] Retried requests carry a fresh `timestamp` and Signature.
- [ ] The Secret Key never appears in log output.
- [ ] Integration test: a GET publish from a `PubNubServer` client succeeds on a keyset that enforces Signatures.
- [ ] DocC on all public Server SDK symbols, including a note that a per-call custom session bypasses Signing.
- [ ] A compiled "create a server client" snippet in the Access Manager snippets area.

## Comments

From ticket 01: delete the placeholder `Sources/PubNubServer/PackageAccessCheck.swift` and its test `Tests/PubNubServerUnitTests/PackageAccessTests.swift` once `PubNubServer` uses a `package` declaration. The `package` access on `PubNubError.init(_:router:...)` and `PubNubError.CorrelationIdentifier` stays.
