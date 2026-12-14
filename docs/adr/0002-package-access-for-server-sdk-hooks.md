---
status: proposed
---

# `package` access for the hooks the Server SDK needs

The Server SDK needs a few Core SDK internals: a hook that adds a request operator last on every built-in session (REST, subscribe, presence), a `PubNubError` initializer, and the default query items. We expose them with Swift's `package` access level (SE-0386, Swift 5.9) rather than `public` or `@_spi`, so they are visible only to modules in this package and the Core SDK's public API is unchanged.

## Considered Options

- **`@_spi(PubNubServer)`**: underscored and unofficial, with no precedent in this repo.
- **Public, general-purpose API**: widens the public surface, which `CODING_STANDARDS.md` discourages for anything consumers don't call themselves.

## Consequences

- Every build system that compiles the Core SDK must pass a package name: Swift Package Manager does this itself, but the Xcode framework targets need `SWIFT_PACKAGE_NAME` and the podspec needs `-package-name`, or `package` declarations fail to compile. This is unverified and stays `proposed` until it is checked.
