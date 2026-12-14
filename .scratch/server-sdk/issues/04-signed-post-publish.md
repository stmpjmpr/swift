# 04: Signed POST publish

**What to build:** A compressed (POST) publish from a `PubNubServer` client succeeds on a keyset that enforces Signatures. This retires risk 2 from the spec.

Spec: `.scratch/server-sdk/spec.md` (Signing; Risks to retire first).

**Blocked by:** 02 (`PubNubServer` signs REST requests).

**Status:** ready-for-agent

- [ ] Integration test: a compressed publish from a `PubNubServer` client succeeds on a Signature-enforcing keyset.
- [ ] If the "`/publish` is signed as GET with no body" rule is rejected by the service, switch POST publish to the v1 format (subscribe key, publish key, path, query; no method, no body, no `v2.` prefix, padding kept), add a pinned Seam 1 test for it, and update the spec's Signing section to record the change.
- [ ] Seam 1 tests reflect whichever rule the service accepts.
