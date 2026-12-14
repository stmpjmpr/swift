# 03: Signing covers subscribe and presence

**What to build:** A `PubNubServer` client can subscribe and stay present on a keyset that enforces Signatures: subscribe, heartbeat and leave requests are all signed, with the Signature computed after `instanceid` is added.

Spec: `.scratch/server-sdk/spec.md` (Core SDK hooks; Seams 3, 4).

**Blocked by:** 02 (`PubNubServer` signs REST requests).

**Status:** resolved

- [x] The Core SDK hook appends the operator last on the subscribe and presence sessions as well as REST, after `instanceid`, for sessions the Core SDK builds itself.
- [x] Seam 3 tests: the operator runs last on each of the REST, subscribe and presence sessions, and sees `instanceid` when `useInstanceId` is on.
- [x] Integration test: a `PubNubServer` client subscribed on a Signature-enforcing keyset receives a published message.
- [x] Integration test (or equivalent assertion): heartbeat and leave from a `PubNubServer` client succeed on a Signature-enforcing keyset.
- [x] Core SDK public API is unchanged.

## Comments

Implemented. The hook `PubNub.init(configuration:logger:appendingRequestOperator:)` keeps its signature. Its DocC and `PubNubServer`'s now say subscribe, heartbeat and leave are signed too.

- **Core hook:** the subscribe and presence session keys in `DependencyContainer` now append the operator after `InstanceIdOperator`, the same way the REST session appends it after `AutomaticRetry`. The REST session has no `instanceid` operator, so on REST "after `instanceid`" just means last.
- **Seam 3 tests:** the REST test from ticket 02 stays. Three new tests build a client through the hook with `useInstanceId: true`, then subscribe, or subscribe and unsubscribe. They check that the operator receives the subscribe, heartbeat and leave requests with the client's `instanceid` already on them. The test operator fails each request it sees, so nothing goes to the network.
- **Seam 4 tests:** a signed subscribe that receives a message the same client publishes. No public API reports whether a heartbeat or leave succeeded, so the heartbeat and leave tests read the response status (200) from the `.networkResponse` trace log through a new `MockNetworkResponseLogWriter` (renamed `ExpectorNetworkResponseLogWriter` in review, since it records nothing and its callback fulfills the expectation).
- **Not run:** the integration tests compile (`xcodebuild build-for-testing`, `PubNubIntegration` scheme), but `PubNubDataSyncTests_Info.plist` has no credentials here. `swiftlint` is not installed.
- **Verified:** `swift build`; `swift test --filter PubNubAppendedRequestOperatorTests`; `xcodebuild test` for the `PubNub` scheme (962 Core and 21 Server SDK unit tests pass). A full `swift test` here fails about 900 Core tests because the test runner can't find the JSON fixture files. That failure has nothing to do with this change: the same fixture tests pass under Xcode.
- **Open decisions:** the heartbeat and leave tests depend on the Core SDK's trace-level network-response log. If that log message changes, the tests will time out instead of failing on the status check.
