# Core SDK follow-ups found while planning the Server SDK

Out of scope for the Server SDK branch; fix separately.

- `MultiplexRequestOperator.init` computes `flatOperators` but assigns `self.operators = operators`, so nested multiplexes are never flattened (`Sources/PubNub/Networking/Request/RequestOperator.swift` ~107-118).
- Sessions injected through `PubNub(configuration:session:subscribeSession:…)` are stored by `register(value:forKey:)` and skip `onValueResolved`, so they get no `InstanceIdOperator`, no session-level automatic retry, and keep `PubNubLogger.defaultLogger()` instead of the instance logger (`Sources/PubNub/DependencyContainer/DependencyContainer.swift` ~79-118, ~202-260).
