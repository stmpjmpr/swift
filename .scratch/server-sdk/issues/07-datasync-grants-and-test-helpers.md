# 07: DataSync grants, and retiring the test helpers

**What to build:** A developer can grant DataSync entities, relationships and memberships, by name and by pattern, through `grantToken`. The repo's integration tests stop hand-rolling Signing and DataSync grants and use the Server SDK instead, so there is one Signing implementation in the repo.

Spec: `.scratch/server-sdk/spec.md` (Grant Token request; Testing Decisions).

**Blocked by:** 05 (Grant Token for channels, channel groups and User IDs).

**Status:** resolved

- [x] `resources` and `patterns` accept DataSync entities, relationships and memberships, sent as `datasync:entities`, `datasync:relationships` and `datasync:memberships`.
- [x] Validation rejects any DataSync permission other than get, create, update and delete with `.invalidArguments`.
- [x] Seam 2 tests cover DataSync bodies and validation.
- [ ] The integration tests' hand-rolled signing and DataSync grant helpers are removed and their callers use the Server SDK; the DataSync integration tests still pass.
- [x] Integration test: a DataSync grant parses back with the same DataSync permissions.
- [x] DocC updated for DataSync resources.

## Comments

Implemented in `Sources/PubNubServer/GrantToken/` and `Tests/PubNubIntegrationTests/Support/`.

- **API:** `PubNubServer.TokenResources` gains `dataSyncEntities`, `dataSyncRelationships` and `dataSyncMemberships`, named like `PAMTokenResource`, each defaulting to `[:]`, so existing callers still compile. The body always sends `datasync:entities`, `datasync:relationships` and `datasync:memberships`, `{}` when empty.
- **Validation:** DataSync types accept get, create, update and delete only. Messages follow ticket 05's format, for example "DataSync entity resource 'x' has permissions not allowed on DataSync entities: read. Allowed: delete, create, get, update". `.dataSyncAll` is rejected, because it includes read, write, manage and join.
- **Tests:** 6 new router tests (DataSync resources body, DataSync patterns body, allowed set passes, a rejection per DataSync type). The 5 existing body expectations now include the empty `datasync:*` maps, as forecast in 05. DocC on `grantToken` and `TokenResources` covers DataSync, and `Snippets/AccessManager/grant-token.swift` has a new `grant-token-datasync` snippet.
- **Helpers:** the CommonCrypto signing and the `URLSession` in `DataSyncTokenGrant.swift` are gone; Signing now exists only in `RequestSigner`. `DataSyncGrant` describes each suite's grant with `TokenResources`. Three of the five suite grants go through `grantToken`. Two can't: `userChannelMembership` needs patterns on the `users` resource type, and `healthcareAdmin` needs nested `pn-projections` meta. Those two go through a test-only `HTTPRouter` routed on `server.pubnub.networkSession`, so the Server SDK still signs them. All DataSync permissions were narrowed from `.dataSyncAll` to get, create, update and delete.
- **Not run:** the DataSync suites and the new DataSync round-trip test (`test_GrantToken_WithDataSyncResourcesAndPatterns_ParsesBackWithSameDataSyncPermissions`). They compile (`xcodebuild build-for-testing -scheme PubNubIntegration`), but `PubNubDataSyncTests_Info.plist` has no credentials here. For that reason the helper box is left unticked: its "DataSync integration tests still pass" part is unverified.
- **Open decisions:**
  - The spec treats `users` as a deprecated alias and doesn't send it. In the Kotlin SDK, though, `users` is the resource type for DataSync built-in Users, separate from `uuids`, and it accepts `create` (`DataSyncGrant.user`). Kotlin also writes `pn-projections` meta for projection grants. If the Server SDK should cover DataSync users and projections, both need a spec change (`grantToken`'s `meta` is scalar-only). Until then the two test-only grants stay.
  - Narrowing `.dataSyncAll` to the four DataSync permissions matches Kotlin ("Only the four DataSync-relevant permission flags"), but it hasn't been checked against the live service.
- **Validation:** `swift build`, `swift test --filter PubNubServerTests` (54 tests), `xcodebuild test -only-testing:PubNubServerTests`, `xcodebuild build -scheme PubNubServerSDK`. `swiftlint --strict` passes on every changed file; the repo's 9 remaining warnings are in ticket 02 files. `diagnose-api-breaking-changes access-manager-server --products PubNubSDK` reports none.
