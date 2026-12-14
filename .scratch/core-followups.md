# Core SDK follow-ups found while planning the Server SDK

Out of scope for the Server SDK branch; fix separately.

- `MultiplexRequestOperator.init` computes `flatOperators` but assigns `self.operators = operators`, so nested multiplexes are never flattened (`Sources/PubNub/Networking/Request/RequestOperator.swift` ~107-118).
- Sessions injected through `PubNub(configuration:session:subscribeSession:…)` are stored by `register(value:forKey:)` and skip `onValueResolved`, so they get no `InstanceIdOperator`, no session-level automatic retry, and keep `PubNubLogger.defaultLogger()` instead of the instance logger (`Sources/PubNub/DependencyContainer/DependencyContainer.swift` ~79-118, ~202-260).
- The built-in REST session carries `configuration.automaticRetry` as its default operator, and `AutomaticRetry.retry` doesn't consult `excluded`, so requests to excluded endpoints (publish, history, files, …) are still retried at session level on a 5xx, 429 or network error; only their per-request operator is dropped (`Sources/PubNub/DependencyContainer/DependencyContainer.swift` `DefaultHTTPSessionDependencyKey`, `Sources/PubNub/Networking/Request/Operators/AutomaticRetry.swift`). The Server SDK's Grant Token and Revoke Token opt out through the `package` `AutomaticRetryExemptRouter` marker.
