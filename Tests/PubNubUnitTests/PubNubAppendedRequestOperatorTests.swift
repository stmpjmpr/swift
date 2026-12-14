//
//  PubNubAppendedRequestOperatorTests.swift
//
//  Copyright (c) PubNub Inc.
//  All rights reserved.
//
//  This source code is licensed under the license found in the
//  LICENSE file in the root directory of this source tree.
//

import XCTest
@testable import PubNubSDK

final class PubNubAppendedRequestOperatorTests: XCTestCase {
  func test_InitAppendingRequestOperator_WithAutomaticRetry_RunsOperatorLastOnRESTSession() throws {
    let config = PubNubConfiguration(
      publishKey: "FakeTestString",
      subscribeKey: "FakeTestString",
      userId: "testUserId",
      automaticRetry: .default
    )
    let appendedOperator = StubRequestOperator()

    let pubnub = PubNub(configuration: config, appendingRequestOperator: appendedOperator)

    let chain = try XCTUnwrap(pubnub.networkSession.defaultRequestOperator as? MultiplexRequestOperator)
    XCTAssertTrue(chain.operators.first is AutomaticRetry)
    XCTAssertEqual(chain.operators.last as? StubRequestOperator, appendedOperator)
  }

  func test_InitAppendingRequestOperator_WhenSubscribing_RunsOperatorAfterInstanceIdOnSubscribeRequest() throws {
    let appendedOperator = MockFailingRequestOperator()
    let subscribeExpect = appendedOperator.expectRequest(pathContaining: "/v2/subscribe/")
    let pubnub = PubNub(configuration: makeInstanceIdConfig(), appendingRequestOperator: appendedOperator)

    pubnub.subscribe(to: ["test-channel"])

    wait(for: [subscribeExpect], timeout: 1.0)
    let request = try XCTUnwrap(appendedOperator.firstRequest(pathContaining: "/v2/subscribe/"))
    XCTAssertEqual(try queryValue(named: "instanceid", in: request), pubnub.instanceID.uuidString)
  }

  func test_InitAppendingRequestOperator_WhenSubscribing_RunsOperatorAfterInstanceIdOnHeartbeatRequest() throws {
    let appendedOperator = MockFailingRequestOperator()
    let heartbeatExpect = appendedOperator.expectRequest(pathContaining: "/heartbeat")
    let pubnub = PubNub(configuration: makeInstanceIdConfig(), appendingRequestOperator: appendedOperator)

    pubnub.subscribe(to: ["test-channel"])

    wait(for: [heartbeatExpect], timeout: 1.0)
    let request = try XCTUnwrap(appendedOperator.firstRequest(pathContaining: "/heartbeat"))
    XCTAssertEqual(try queryValue(named: "instanceid", in: request), pubnub.instanceID.uuidString)
  }

  func test_InitAppendingRequestOperator_WhenUnsubscribing_RunsOperatorAfterInstanceIdOnLeaveRequest() throws {
    let appendedOperator = MockFailingRequestOperator()
    let leaveExpect = appendedOperator.expectRequest(pathContaining: "/leave")
    let pubnub = PubNub(configuration: makeInstanceIdConfig(), appendingRequestOperator: appendedOperator)
    pubnub.subscribe(to: ["test-channel"])

    pubnub.unsubscribe(from: ["test-channel"])

    wait(for: [leaveExpect], timeout: 1.0)
    let request = try XCTUnwrap(appendedOperator.firstRequest(pathContaining: "/leave"))
    XCTAssertEqual(try queryValue(named: "instanceid", in: request), pubnub.instanceID.uuidString)
  }
}

// MARK: - Helpers

private extension PubNubAppendedRequestOperatorTests {
  func makeInstanceIdConfig() -> PubNubConfiguration {
    PubNubConfiguration(
      publishKey: "FakeTestString",
      subscribeKey: "FakeTestString",
      userId: "testUserId",
      useInstanceId: true,
      automaticRetry: nil
    )
  }

  func queryValue(named name: String, in request: URLRequest) throws -> String? {
    let url = try XCTUnwrap(request.url)
    let components = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
    return components.queryItems?.first { $0.name == name }?.value
  }
}

/// Records every request it receives, then fails it so that nothing reaches the network
private final class MockFailingRequestOperator: RequestOperator {
  private struct MutationRefused: Error {}

  private let lock = NSLock()
  private var requests: [URLRequest] = []
  private var pendingExpectations: [(pathMarker: String, expectation: XCTestExpectation)] = []

  func expectRequest(pathContaining pathMarker: String) -> XCTestExpectation {
    let expectation = XCTestExpectation(description: "Request with path containing \(pathMarker)")
    lock.synchronize { pendingExpectations.append((pathMarker, expectation)) }
    return expectation
  }

  func firstRequest(pathContaining pathMarker: String) -> URLRequest? {
    lock.synchronize { requests.first { $0.url?.path.contains(pathMarker) ?? false } }
  }

  func mutate(
    _ urlRequest: URLRequest,
    for _: SessionReplaceable,
    completion: @escaping (Result<URLRequest, Error>) -> Void
  ) {
    let path = urlRequest.url?.path ?? ""
    let matched = lock.synchronize {
      requests.append(urlRequest)
      let matched = pendingExpectations.filter { path.contains($0.pathMarker) }
      pendingExpectations.removeAll { path.contains($0.pathMarker) }
      return matched
    }
    matched.forEach { $0.expectation.fulfill() }
    completion(.failure(MutationRefused()))
  }
}
