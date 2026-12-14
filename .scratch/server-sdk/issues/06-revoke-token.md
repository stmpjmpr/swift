# 06: Revoke Token

**What to build:** A developer calls `revokeToken` on a `PubNubServer` client with a previously granted Token and is told when it has been invalidated.

Spec: `.scratch/server-sdk/spec.md` (Revoke Token request; Seams 2, 4).

**Blocked by:** 05 (Grant Token for channels, channel groups and User IDs).

**Status:** ready-for-agent

- [ ] `revokeToken` takes the Token and the standard per-call request configuration and completes with `Result<Void, Error>`.
- [ ] The request is `DELETE /v3/pam/{subscribeKey}/grant/{token}` with the Token percent-encoded using the canonical Access Manager encoding, no body, and no `auth`.
- [ ] An empty Token fails before any network call with `.missingRequiredParameter` and a specific message.
- [ ] Service errors surface as `PubNubError`. No automatic retry.
- [ ] Seam 2 tests cover path, method, Token encoding (including reserved characters) and the empty-Token error.
- [ ] Integration test: grant a Token, revoke it, and the revoke completes successfully.
- [ ] DocC on the new public API and a compiled revoke snippet.
