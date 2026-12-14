//
//  PubNubServerGrantTokenTests.swift
//
//  Copyright (c) PubNub Inc.
//  All rights reserved.
//
//  This source code is licensed under the license found in the
//  LICENSE file in the root directory of this source tree.
//

import XCTest
import PubNubSDK
import PubNubServerSDK

final class PubNubServerGrantTokenTests: XCTestCase {
  func test_GrantToken_WithNoResourcesOrPatterns_CompletesWithMissingRequiredParameter() {
    let grantExpect = XCTestExpectation(description: "Grant Token response")
    let server = makeServer()

    server.grantToken(ttl: 60) { result in
      switch result {
      case .success:
        XCTFail("Grant Token unexpectedly succeeded")
      case let .failure(error):
        XCTAssertEqual(error.pubNubError?.reason, .missingRequiredParameter)
      }
      grantExpect.fulfill()
    }

    wait(for: [grantExpect], timeout: 1.0)
  }

  func test_GrantToken_WithJoinOnChannelGroup_CompletesWithInvalidArgumentsOnResponseQueue() {
    let grantExpect = XCTestExpectation(description: "Grant Token response")
    let server = makeServer()
    let responseQueue = DispatchQueue(label: "grant-token-response")
    let queueKey = DispatchSpecificKey<String>()
    responseQueue.setSpecific(key: queueKey, value: "grant-token-response")

    server.grantToken(
      ttl: 60,
      resources: PubNubServer.TokenResources(groups: ["cg-1": .join]),
      custom: PubNub.RequestConfiguration(responseQueue: responseQueue)
    ) { result in
      switch result {
      case .success:
        XCTFail("Grant Token unexpectedly succeeded")
      case let .failure(error):
        XCTAssertEqual(error.pubNubError?.reason, .invalidArguments)
        XCTAssertEqual(DispatchQueue.getSpecific(key: queueKey), "grant-token-response")
      }
      grantExpect.fulfill()
    }

    wait(for: [grantExpect], timeout: 1.0)
  }
}

// MARK: - Helpers

private extension PubNubServerGrantTokenTests {
  func makeServer() -> PubNubServer {
    PubNubServer(
      configuration: PubNubConfiguration(publishKey: "pub-key", subscribeKey: "sub-key", userId: "server-user"),
      secretKey: "sec-key-test-only"
    )
  }
}
