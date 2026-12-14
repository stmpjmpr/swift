//
//  PubNubServerRevokeTokenTests.swift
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

final class PubNubServerRevokeTokenTests: XCTestCase {
  func test_RevokeToken_WithEmptyToken_CompletesWithMissingRequiredParameterOnResponseQueue() {
    let revokeExpect = XCTestExpectation(description: "Revoke Token response")
    let server = PubNubServer(
      configuration: PubNubConfiguration(publishKey: "pub-key", subscribeKey: "sub-key", userId: "server-user"),
      secretKey: "sec-key-test-only"
    )
    let responseQueue = DispatchQueue(label: "revoke-token-response")
    let queueKey = DispatchSpecificKey<String>()
    responseQueue.setSpecific(key: queueKey, value: "revoke-token-response")

    server.revokeToken("", custom: PubNub.RequestConfiguration(responseQueue: responseQueue)) { result in
      switch result {
      case .success:
        XCTFail("Revoke Token unexpectedly succeeded")
      case let .failure(error):
        XCTAssertEqual(error.pubNubError?.reason, .missingRequiredParameter)
        XCTAssertEqual(DispatchQueue.getSpecific(key: queueKey), "revoke-token-response")
      }
      revokeExpect.fulfill()
    }

    wait(for: [revokeExpect], timeout: 1.0)
  }
}
