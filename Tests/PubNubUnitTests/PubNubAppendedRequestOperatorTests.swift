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
}
