# Spec: Server SDK (Signing, Grant Token, Revoke Token)

Status: ready-for-agent

See `GLOSSARY.md` for vocabulary, and ADR-0001 (the Server SDK holds the Secret Key) and ADR-0002 (`package` access for Server SDK hooks).

## Problem Statement

A developer who wants to run PubNub's administrative Access Manager operations from Swift cannot. The Swift SDK can parse a Token and set it on a client, but it cannot sign requests with a Secret Key, issue a Token (Grant Token), or invalidate one (Revoke Token). Teams that use Swift for their backends, admin tools, or trusted internal apps must either run a second SDK in another language alongside their Swift code, or hand-roll the signature algorithm and REST calls themselves, as this repo's own integration tests currently do. Meanwhile, the great majority of Swift SDK consumers are client apps that must never hold a Secret Key and should not carry server-only code in their binaries.

## Solution

Add an optional **Server SDK** library, `PubNubServerSDK`, alongside the existing **Core SDK** (`PubNubSDK`). A developer who needs server capabilities links the Server SDK and creates a `PubNubServer` client from a normal `PubNubConfiguration` plus a Secret Key. That client:

- Signs every request it sends (publish, subscribe, presence, history, and so on) except `/time`, so it works on keysets that require Signatures.
- Offers Grant Token, which issues a Token for channels, channel groups, User IDs and DataSync entities, relationships and memberships, by name or by pattern, optionally bound to an Authorized User ID, with a TTL and optional metadata.
- Offers Revoke Token, which invalidates a Token before it expires.
- Exposes the underlying `PubNub` client for every other operation, so the rest of the SDK works exactly as it does today, but signed.

Apps that link only the Core SDK are unchanged: no Secret Key concept, no server code, no API changes.

## User Stories

### Creating a server client

1. As a backend developer, I want to add a separate `PubNubServerSDK` library to my package, so that I get server capabilities without changing how I use the Core SDK.
2. As an iOS app developer, I want the Core SDK to contain no Secret Key code, so that my app binary does not grow with server concerns I never use.
3. As a backend developer, I want to create a `PubNubServer` from my existing `PubNubConfiguration` plus a Secret Key, so that I don't learn a second configuration model.
4. As a backend developer, I want the Secret Key to be an initializer argument rather than a configuration field, so that it can't be accidentally serialised, logged or copied along with the configuration.
5. As a backend developer, I want to pass my own logger to `PubNubServer`, so that its logs go wherever my other PubNub logs go.
6. As a backend developer, I want the Secret Key never to appear in any log output, so that turning on debug logging doesn't leak it.
7. As a developer of a trusted internal Apple-platform app, I want the Server SDK to work on iOS, tvOS, watchOS, visionOS and macOS, so that I'm not forced to stand up a separate backend for a trusted tool.
8. As a developer, I want the Server SDK installable through Swift Package Manager and Carthage, so that I can use the same distribution channel as the Core SDK.
9. As a CocoaPods user of the Core SDK, I want my pod to contain only the Core SDK, so that I'm not silently shipped server code.

### Signing

10. As a backend developer on a keyset that requires Signatures, I want every request from my `PubNubServer` client to carry a valid Signature, so that publish, subscribe, presence, history and everything else succeed.
11. As a backend developer, I want subscribe and presence heartbeat/leave requests signed too, not just REST calls, so that long-running server subscribers work on signed keysets.
12. As a backend developer, I want retried requests to be re-signed with a fresh timestamp, so that retries don't fail on a stale Signature.
13. As a backend developer, I want compressed (POST) publishes to be signed in a format the service accepts, so that large messages publish successfully.
14. As a backend developer, I want `/time` requests left unsigned, matching the JavaScript SDK, so that behaviour is consistent across SDKs.
15. As a backend developer, I want channel names, metadata and other values containing reserved or non-ASCII characters to sign correctly, so that unusual names don't cause signature failures.
16. As a backend developer, I want the Signature computed from the request exactly as it will be sent, including query items added late in the pipeline (such as `instanceid`), so that the service's verification matches.
17. As a developer, I want the documentation to state that a per-call custom session bypasses Signing, so that I'm not surprised by a 403 when I supply my own session.

### Grant Token

18. As a backend developer, I want to call `grantToken` on my `PubNubServer` client and receive the Token string, so that I can hand it to a client app.
19. As a backend developer, I want to grant permissions on specific channels, channel groups and User IDs by name, so that I can give a client exactly the access it needs.
20. As a backend developer, I want to grant permissions by regular-expression pattern for each resource type, so that I can cover families of resources such as `room-.*`.
21. As a backend developer, I want to grant permissions on DataSync entities, relationships and memberships, so that DataSync clients can be authorised the same way as everything else.
22. As a backend developer, I want to describe resources and patterns in the same shape that `parse(token:)` returns, so that what I grant and what I read back look the same.
23. As a backend developer, I want to express permissions using the existing `PAMPermission` option set, so that I don't learn a second permission vocabulary.
24. As a backend developer, I want to bind a Token to an Authorized User ID, so that only that user can use it.
25. As a backend developer, I want to set a required TTL in minutes, so that every Token expires.
26. As a backend developer, I want the service, not the SDK, to judge whether my TTL is in range, so that the SDK never disagrees with the service's current limits.
27. As a backend developer, I want to attach scalar metadata to a Token, so that I can carry context such as a role name or tenant ID inside it.
28. As a backend developer, I want a clear error before any network call if I request a permission a resource type doesn't support (for example `join` on a channel group), so that I find mistakes immediately rather than via an opaque service error.
29. As a backend developer, I want a clear error before any network call if I grant no resources and no patterns at all, so that I don't issue a useless Token.
30. As a backend developer, I want service rejections (for example a 403 or a malformed pattern) reported as `PubNubError` values with the same reasons the rest of the SDK uses, so that my existing error handling applies.
31. As a backend developer, I want to choose the queue my completion runs on, and to override the configuration per call, through the same per-call request configuration every other API takes, so that `grantToken` behaves like the rest of the SDK.
32. As a backend developer, I want a Token I just granted to parse back with `parse(token:)` into exactly the permissions I asked for, so that I can verify or log what I issued.

### Revoke Token

33. As a backend developer, I want to call `revokeToken` with a Token and be told when it has been invalidated, so that I can cut off a compromised or departed client before the TTL expires.
34. As a backend developer, I want an empty Token rejected before any network call, so that a bug in my code doesn't produce a confusing service error.
35. As a backend developer, I want Tokens containing any characters to be encoded safely in the request, so that revoking never fails because of the Token's contents.
36. As a backend developer, I want revoke errors reported as `PubNubError` values, so that my error handling is uniform.

### Using the rest of the SDK

37. As a backend developer, I want to reach the full `PubNub` API through my `PubNubServer` client, so that I can publish, subscribe and use every other feature with Signing applied.
38. As a backend developer, I want `PubNubServer` to refuse custom sessions at construction, so that I can't accidentally create a client that silently sends unsigned requests.

### Documentation and release

39. As a developer reading the docs, I want DocC on every public Server SDK symbol, so that I can use it without reading source.
40. As a developer, I want compiled snippets showing how to create a server client, grant a Token and revoke a Token, so that I can copy working code.
41. As a maintainer, I want the changelog and feature codes (`ACCESS-GRANT-TOKEN`, `ACCESS-REVOKE-TOKEN`, `ACCESS-SECRET-KEY-ALL-ACCESS`) recorded in the release metadata, so that cross-SDK feature tracking is accurate.
42. As a maintainer, I want the version left unchanged until upstream release is discussed, so that this fork doesn't pre-empt upstream versioning.

### Maintainers and tests

43. As a maintainer, I want the integration tests' hand-rolled signing and grant helpers replaced by the Server SDK, so that there is one implementation of Signing in the repo.
44. As a maintainer, I want the Core SDK's public API unchanged by this work, so that Core SDK consumers see no difference.
45. As a maintainer, I want the hooks the Server SDK needs exposed with `package` access, so that they are invisible to ordinary consumers.

## Implementation Decisions

### Modules

- **Core SDK (`PubNubSDK`)**: gains no Secret Key concept and no public API. It gains a small set of `package`-access hooks (ADR-0002):
  - A way to construct a `PubNub` with a request operator that is appended **last** to the default operator chain of every built-in session (REST, subscribe, presence), after `instanceid`, so it sees the final request. It applies only to sessions the Core SDK builds itself.
  - A `PubNubError` initializer usable from the Server SDK, so Server SDK errors are ordinary `PubNubError` values.
  - Access to the default query items (`pnsdk`, `uuid`) so Server SDK requests identify themselves like Core SDK requests.
  - A marker protocol for routers that `AutomaticRetry` never retries, so Grant Token and Revoke Token stay out of the built-in REST session's automatic retry (added in review).
- **Server SDK (`PubNubServerSDK`)**: a new library product and module in the same package, depending on the Core SDK. It contains `PubNubServer`, the Signing operator and the pure Signature calculation, the Grant Token and Revoke Token request builders and their input types.

### Public API (Server SDK)

- `PubNubServer` is a distinct type, created with a `PubNubConfiguration`, a Secret Key, and an optional logger. It takes no session parameters.
- It exposes the wrapped client as `pubnub: PubNub`.
- `grantToken` takes: a required `ttl` in minutes; an optional `authorizedUserId`; `resources` and `patterns`, each shaped like a parsed Token's resources (channels, channel groups, User IDs, DataSync entities, relationships, memberships, each a map from name or pattern to `PAMPermission`); optional `meta` as a map of string to `JSONCodableScalar`; and the standard per-call request configuration. It completes with `Result<String, Error>`.
- `revokeToken` takes the Token and the standard per-call request configuration, and completes with `Result<Void, Error>`.
- Both use completion handlers, matching every other SDK API. There is no async/await variant.
- Grant Token and Revoke Token do not use automatic retry in v1.

### Signing

- Every request from a built-in session of a `PubNubServer`'s client is signed, except requests whose path starts with `/time`.
- Before signing, a `timestamp` query item (Unix time in whole seconds) is added. The `signature` query item is added after the Signature is computed.
- String to sign: `METHOD\nPUBLISH_KEY\nPATH\nQUERY\n` followed by the body, where:
  - `PATH` is the request's percent-encoded path, as sent.
  - `QUERY` is every query item on the final request including `timestamp`, values decoded and then re-encoded with the canonical Access Manager encoding (only `A-Z a-z 0-9 - _ .` left unencoded; space as `%20`; `! ~ * ' ( )` encoded; UTF-8 with uppercase hex), keys unencoded, sorted by key in byte order.
  - The body is appended only for POST, PATCH and PUT, as UTF-8 text.
  - Requests whose path starts with `/publish` are signed as `GET` with no body, regardless of their actual method, matching the JavaScript SDK. This must be confirmed against the live service; if it fails, fall back to the v1 format used by Kotlin and Java (subscribe key, publish key, path, query; no method, no body, no prefix, padding kept).
- HMAC-SHA256 over the UTF-8 string, keyed by the UTF-8 Secret Key, using CryptoKit.
- Signature value: `v2.` followed by base64 of the digest with `+` → `-`, `/` → `_`, and trailing `=` removed.
- Retries rebuild and re-mutate the request, so each attempt gets a fresh timestamp and Signature.

### Grant Token request

- `POST /v3/pam/{subscribeKey}/grant`, JSON body, no `auth` query item.
- Body: `ttl`; `permissions` containing `resources` and `patterns` (each with `channels`, `groups`, `uuids`, `datasync:entities`, `datasync:relationships`, `datasync:memberships`, each a map of name to bitmask integer, empty maps emitted as `{}`), `meta` (always present, `{}` when empty), and `uuid` for the Authorized User ID when set. The deprecated `spaces` and `users` keys are not sent.
- Bitmask values are the existing `PAMPermission` raw values: read 1, write 2, manage 4, delete 8, create 16, get 32, update 64, join 128.
- Allowed permissions per resource type, validated before sending:
  - Channels: read, write, manage, delete, create, get, update, join.
  - Channel groups: read, manage.
  - User IDs: get, update, delete.
  - DataSync entities, relationships, memberships: get, create, update, delete.
- Validation errors (before any network call) use existing reasons: `.missingRequiredParameter` when resources and patterns are both empty, `.invalidArguments` when a permission is not allowed for its resource type. Each carries a specific message.
- The response's `data.token` is returned. Error responses go through the Core SDK's default error decoding, so a 403 becomes `.forbidden`.

### Revoke Token request

- `DELETE /v3/pam/{subscribeKey}/grant/{token}`, with the Token percent-encoded in the path using the canonical Access Manager encoding. No body, no `auth` query item.
- An empty Token fails before any network call with `.missingRequiredParameter`.

### Logging

- `PubNubServer` never logs the Secret Key. Network logging of the signed request (URL including `timestamp` and `signature`) is the Core SDK's existing behaviour and is acceptable: the Signature does not reveal the Secret Key.

### Packaging and build

- Swift Package Manager: a new library product and target `PubNubServerSDK` depending on `PubNubSDK`, plus a `PubNubServerTests` test target.
- Xcode project: a new framework target for the Server SDK with a shared scheme (for Carthage), and a unit test target included in the existing `PubNub` scheme. Both Core and Server framework targets set a common Swift package name so `package` access compiles.
- CocoaPods: the podspec's source files are narrowed to the Core SDK only, and it passes a package name so `package` declarations compile.
- Platforms: same minimums as the Core SDK.
- Release metadata: the feature codes `ACCESS-GRANT-TOKEN`, `ACCESS-REVOKE-TOKEN`, `ACCESS-SECRET-KEY-ALL-ACCESS` in `.pubnub.yml`, and the release notes drafted as `feat:` lines for the upstream PR body. The branch adds no changelog entry: upstream's release command writes it, with the version bump, from the PR body. No version bump in any file.

### Risks to retire first

1. **`package` access across build systems**: confirm that the Xcode framework targets and the CocoaPods build compile the Core SDK with `package` declarations once a package name is set. ADR-0002 stays `proposed` until this is confirmed; if it fails, revisit the exposure mechanism before building on it.
2. **Signing of POST publish**: confirm against a live, signature-enforcing keyset that a POST publish signed as `GET` with no body is accepted; otherwise switch to the v1 format.

## Testing Decisions

- Good tests exercise external behaviour at the seam: given inputs, assert the observable output (a Signature string, a request's path/method/query/body, a validation error's reason and message, a live round trip). They do not assert on private helpers or intermediate strings beyond what the seam returns. Follow the `swift-test-writer` skill: `test_<Scenario>_<ExpectedOutcome>` names, Arrange/Act/Assert, expected values written inline, no sleeps, assertions on exact `PubNubError` reasons, no test-only production code, no access widening.
- **Seam 1: Signature calculation** (Server SDK, internal). Pinned vectors:
  - The JavaScript SDK's full-request vectors (secret `mySecretKey`, publish key `myPublishKey`, subscribe key `mySubscribeKey`, user `myUUID`, timestamp `1317427200`), seven of which were independently recomputed during planning.
  - The JavaScript SDK's raw HMAC vectors, including a POST grant body with non-ASCII characters and a Unicode secret.
  - Kotlin's raw HMAC vector: key `key`, data `data` → `UDH-PZicbRU3oBP6bnOdojRj_a7DtwE32Cjjas4iG9A=` before prefixing and padding removal.
  - Cases for: reserved characters (`! ~ * ' ( )`, space, comma, slash) and non-ASCII in query values; sort order; body included for POST/PATCH/PUT and excluded for GET/DELETE; `/publish` signed as GET without body; `/time` not signed.
- **Seam 2: Grant Token and Revoke Token request builders** (Server SDK, internal). Prior art: the Core SDK's router tests (build with a test configuration, assert path, method, query, headers, body and validation with no session). Assert exact JSON bodies for representative grants (resources only, patterns only, both, Authorized User ID, meta, DataSync), every per-resource-type permission rule, the empty-grant error, the empty-Token error, and Token path encoding.
- **Seam 3: Core hook** (Core SDK, `package` access, Core unit tests). Assert that an operator supplied through the hook is applied last on the REST, subscribe and presence sessions, after `instanceid`. Prior art: the existing request-mutator and request-ID operator tests.
- **Seam 4: Public `PubNubServer` API** (integration tests, real keyset with a Secret Key, using the existing `PubNubSecretKey` test setting). Grant then parse then revoke; a signed POST publish (retires risk 2); a signed subscribe. Use unique IDs and clean up with `defer`, per the integration-test rules.
- The integration tests' existing hand-rolled signing and DataSync grant helpers are replaced by the Server SDK.
- Contract tests are not modified.
- Snippets for the Server SDK are compiled by `swift build`.

## Out of Scope

- Legacy Access Manager: Grant (with Auth Keys) and Audit.
- DataSync projections and Token categories ("all channels" / "all User IDs").
- The deprecated `spaces` and `users` grant aliases.
- Exposing anything through the KMP bridge, including backing Kotlin Multiplatform's unimplemented iOS `grantToken` / `revokeToken`.
- async/await variants.
- Automatic retry for Grant Token and Revoke Token (and any new `AutomaticRetry.Endpoint` case).
- Custom sessions on `PubNubServer`; fixing the injected-session setup bug and the `MultiplexRequestOperator` flattening bug (tracked in `.scratch/core-followups.md`).
- Redacting Tokens or Signatures from the Core SDK's existing network logging.
- A version bump, an upstream PR, or any push beyond the fork.

## Further Notes

- The SDKs differ in a few signing details: JavaScript skips `/time` while Kotlin signs it; JavaScript signs POST publish as GET while Kotlin and Java use v1. This spec follows JavaScript throughout.
- The Kotlin SDK's iOS target currently leaves `grantToken` and `revokeToken` unimplemented and never passes a Secret Key to Swift. The Server SDK could later fill that gap; worth raising in any upstream discussion.
- The Core SDK's README already says to keep the Secret Key on the backend. The Server SDK's documentation should explain when holding it on a device is acceptable (trusted internal tools) without encouraging it in consumer apps.
- When committing, keep fork-only tooling (`AGENTS.md` agent-skills block, `docs/agents/`, `.scratch/`) in separate commits from the feature and its design docs, so it can be left out of an upstream PR.
