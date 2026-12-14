# 05: Grant Token for channels, channel groups and User IDs

**What to build:** A developer calls `grantToken` on a `PubNubServer` client and receives a Token granting the requested permissions on channels, channel groups and User IDs, by name and by pattern, optionally bound to an Authorized User ID, with a TTL and optional meta. Mistakes a client can detect are reported before any network call.

Spec: `.scratch/server-sdk/spec.md` (Public API; Grant Token request; Seams 2, 4).

**Blocked by:** 02 (`PubNubServer` signs REST requests).

**Status:** ready-for-agent

- [ ] `grantToken` takes required `ttl`, optional `authorizedUserId`, `resources` and `patterns` shaped like a parsed Token's resources (channels, channel groups, User IDs, each mapped to `PAMPermission`), optional `meta` of `JSONCodableScalar` values, and the standard per-call request configuration; it completes with `Result<String, Error>`.
- [ ] The request is `POST /v3/pam/{subscribeKey}/grant` with the spec's JSON body (empty maps emitted, `meta` always present, `uuid` only when an Authorized User ID is set, no `spaces`/`users`), carries the Core SDK's default `pnsdk` and `uuid` query items, and no `auth`.
- [ ] The Core SDK offers `package`-access to a `PubNubError` initializer and the default query items; Core SDK public API is unchanged.
- [ ] Validation before any network call: empty resources and patterns fail with `.missingRequiredParameter`; a permission not allowed for its resource type (channel groups: read, manage; User IDs: get, update, delete) fails with `.invalidArguments`; each with a specific message.
- [ ] Service errors surface as `PubNubError` through the Core SDK's default decoding (403 → `.forbidden`).
- [ ] No automatic retry.
- [ ] Seam 2 tests assert exact path, method, query and body for representative grants, and every validation rule.
- [ ] Integration test: grant a Token, then `parse(token:)` returns the same TTL, Authorized User ID, meta and permissions.
- [ ] DocC on the new public API and a compiled grant snippet.
