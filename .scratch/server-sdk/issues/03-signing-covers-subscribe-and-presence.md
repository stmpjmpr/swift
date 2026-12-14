# 03: Signing covers subscribe and presence

**What to build:** A `PubNubServer` client can subscribe and stay present on a keyset that enforces Signatures: subscribe, heartbeat and leave requests are all signed, with the Signature computed after `instanceid` is added.

Spec: `.scratch/server-sdk/spec.md` (Core SDK hooks; Seams 3, 4).

**Blocked by:** 02 (`PubNubServer` signs REST requests).

**Status:** ready-for-agent

- [ ] The Core SDK hook appends the operator last on the subscribe and presence sessions as well as REST, after `instanceid`, for sessions the Core SDK builds itself.
- [ ] Seam 3 tests: the operator runs last on each of the REST, subscribe and presence sessions, and sees `instanceid` when `useInstanceId` is on.
- [ ] Integration test: a `PubNubServer` client subscribed on a Signature-enforcing keyset receives a published message.
- [ ] Integration test (or equivalent assertion): heartbeat and leave from a `PubNubServer` client succeed on a Signature-enforcing keyset.
- [ ] Core SDK public API is unchanged.
