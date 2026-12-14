# 05: Grant Token for channels, channel groups and User IDs

**What to build:** A developer calls `grantToken` on a `PubNubServer` client and receives a Token granting the requested permissions on channels, channel groups and User IDs, by name and by pattern, optionally bound to an Authorized User ID, with a TTL and optional meta. Mistakes a client can detect are reported before any network call.

Spec: `.scratch/server-sdk/spec.md` (Public API; Grant Token request; Seams 2, 4).

**Blocked by:** 02 (`PubNubServer` signs REST requests).

**Status:** resolved

- [x] `grantToken` takes required `ttl`, optional `authorizedUserId`, `resources` and `patterns` shaped like a parsed Token's resources (channels, channel groups, User IDs, each mapped to `PAMPermission`), optional `meta` of `JSONCodableScalar` values, and the standard per-call request configuration; it completes with `Result<String, Error>`.
- [x] The request is `POST /v3/pam/{subscribeKey}/grant` with the spec's JSON body (empty maps emitted, `meta` always present, `uuid` only when an Authorized User ID is set, no `spaces`/`users`), carries the Core SDK's default `pnsdk` and `uuid` query items, and no `auth`.
- [x] The Core SDK offers `package`-access to a `PubNubError` initializer and the default query items; Core SDK public API is unchanged.
- [x] Validation before any network call: empty resources and patterns fail with `.missingRequiredParameter`; a permission not allowed for its resource type (channel groups: read, manage; User IDs: get, update, delete) fails with `.invalidArguments`; each with a specific message.
- [x] Service errors surface as `PubNubError` through the Core SDK's default decoding (403 → `.forbidden`).
- [x] No automatic retry.
- [x] Seam 2 tests assert exact path, method, query and body for representative grants, and every validation rule.
- [x] Integration test: grant a Token, then `parse(token:)` returns the same TTL, Authorized User ID, meta and permissions.
- [x] DocC on the new public API and a compiled grant snippet.

## Comments

Implemented in `Sources/PubNubServer/GrantToken/`.

- **API:** `PubNubServer.grantToken(ttl:authorizedUserId:resources:patterns:meta:custom:completion:)`. `resources` and `patterns` are `PubNubServer.TokenResources(channels:groups:uuids:)`, with the same property names as `PAMTokenResource`, so `parse(token:).resources.channels` compares directly. `PAMTokenResource` itself can't be the input because its init is internal and widening it would change Core public API. The completion isn't optional, because a grant whose Token you discard does nothing.
- **Core hooks:** `HTTPRouter.defaultQueryItems` is now `package`. `PubNubError.init(_:router:...)` was already `package` from ticket 02. `diagnose-api-breaking-changes` reports no changes to `PubNubSDK`.
- **Request:** `GrantTokenRouter` uses `pamVersion = .none`, so no `auth` is sent, and `service = .unknown`, because Core has no Access Manager `PubNubService` case. The body is encoded with sorted keys, which keeps it and its Signature deterministic. `meta` and `uuid` go inside `permissions`, matching the REST API and the old test helper.
- **Validation:** checks keys first, then that the grant isn't empty, then permissions. It reports every disallowed entry as its own `details` string: resources before patterns, then by type, then by name. Permissions are listed in bit order, for example "Allowed: delete, get, update". Unknown bits are rejected on every type, including channels. An entry with `.none` (0) passes.
- **For 07:** add `dataSyncEntities`, `dataSyncRelationships` and `dataSyncMemberships` to `TokenResources`, with `[:]` defaults so the change stays source-compatible. Also add cases to `TokenResourceType` (allowed permissions and names), and add the `datasync:*` keys to `GrantTokenRequestBody.Resources`. The body doesn't send `datasync:*` keys yet, so every expected body in `GrantTokenRouterTests` will change when 07 adds them.
- **For 06:** reuse the `GrantTokenRouter` pattern (`pamVersion = .none`, a `validationError` override, `requestOperator: nil`). The grant integration test has no `defer` cleanup because there is no revoke yet; once `revokeToken` exists, revoke the granted Token in a `defer`.
- **Retry:** no per-request retry operator is attached. The built-in REST session still has `configuration.automaticRetry` as a default operator, so a 5xx/429/network failure can still be retried at session level. Core's "excluded" endpoints behave the same way. Turning that off needs a Core change; it is out of scope here and worth adding to `.scratch/core-followups.md`. *Fixed in review:* `AutomaticRetry` now declines to retry routers that conform to the `package` marker `AutomaticRetryExemptRouter` (ADR-0002), which `GrantTokenRouter` and `RevokeTokenRouter` do through the Server SDK's `AccessManagerRouter`. Endpoint tests with a per-call stub session prove a 500 and a network error aren't retried. Core's own excluded endpoints are recorded in `.scratch/core-followups.md`.
- **Tests:** 22 router tests cover exact bodies, query items, every validation rule, 403 → `.forbidden` and token decoding. *Review:* the 403 and token-decoding cases moved to public-API endpoint tests (`PubNubServerGrantTokenTests`) on a per-call custom session backed by `Support/StubURLProtocol.swift`. 2 public-API tests check that validation fails before any network call and that the completion runs on the per-call `responseQueue`.
- **Not run:** the integration test (grant, then `parse(token:)`). It compiles (`xcodebuild build-for-testing -scheme PubNubIntegration`), but `PubNubDataSyncTests_Info.plist` has no credentials here.
- **Lint:** the new and changed files pass `swiftlint --strict`. `RequestSignerTests.swift` (ticket 02) has 8 existing `line_length` violations.
- **Environment:** under `swift test`, Core tests that load JSON fixtures fail to find their resources here. The same classes pass under `xcodebuild`.
- **Open decisions:** the snippet uses the unreleased `PubNubServerSDK`, as in ticket 02. An empty `authorizedUserId` is sent as `"uuid":""` and left to the service to judge.
