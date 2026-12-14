# The Server SDK, not the Core SDK, holds the Secret Key

Signing, Grant Token and Revoke Token live in a separate, optional Server SDK library that depends on the Core SDK; the Core SDK has no concept of a Secret Key. Server usage is far less common than client usage, so this keeps the binaries of the many apps that embed the Core SDK free of server concerns, while the few that need them link the Server SDK. The Server SDK runs on any platform the Core SDK supports.

## Considered Options

- **Secret Key in the Core SDK, with a warning on client platforms.** Rejected: every app would carry server code it never uses.
- **One set of sources built twice, with server code switched on by a flag.** Rejected: Swift Package Manager at tools version 5.9 has no consumer-selectable switch (package traits need 6.1), and an app that ended up with both builds would see two copies of every PubNub type.
- **A separate package or repository.** Rejected: the Server SDK needs non-public hooks into the Core SDK, and keeping both in one package keeps them versioned and released together.

## Consequences

- The Core SDK exposes the hooks the Server SDK needs (such as adding a request operator to every built-in session) through `package` access, so they are invisible to ordinary consumers. See ADR-0002.
- CocoaPods ships only the Core SDK; the podspec must not pick up the Server SDK's sources.
