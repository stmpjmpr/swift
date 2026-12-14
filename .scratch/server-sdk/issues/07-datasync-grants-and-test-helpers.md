# 07: DataSync grants, and retiring the test helpers

**What to build:** A developer can grant DataSync entities, relationships and memberships, by name and by pattern, through `grantToken`. The repo's integration tests stop hand-rolling Signing and DataSync grants and use the Server SDK instead, so there is one Signing implementation in the repo.

Spec: `.scratch/server-sdk/spec.md` (Grant Token request; Testing Decisions).

**Blocked by:** 05 (Grant Token for channels, channel groups and User IDs).

**Status:** ready-for-agent

- [ ] `resources` and `patterns` accept DataSync entities, relationships and memberships, sent as `datasync:entities`, `datasync:relationships` and `datasync:memberships`.
- [ ] Validation rejects any DataSync permission other than get, create, update and delete with `.invalidArguments`.
- [ ] Seam 2 tests cover DataSync bodies and validation.
- [ ] The integration tests' hand-rolled signing and DataSync grant helpers are removed and their callers use the Server SDK; the DataSync integration tests still pass.
- [ ] Integration test: a DataSync grant parses back with the same DataSync permissions.
- [ ] DocC updated for DataSync resources.
