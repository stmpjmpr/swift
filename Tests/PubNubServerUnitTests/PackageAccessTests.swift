//
//  PackageAccessTests.swift
//
//  Copyright (c) PubNub Inc.
//  All rights reserved.
//
//  This source code is licensed under the license found in the
//  LICENSE file in the root directory of this source tree.
//

import XCTest
import PubNubSDK
@testable import PubNubServerSDK

final class PackageAccessTests: XCTestCase {
  func test_PackageAccessError_CarriesRequestedReason() {
    let reason = PubNubError.Reason.missingRequiredParameter

    let error = PackageAccessCheck.error(reason)

    XCTAssertEqual(error.reason, .missingRequiredParameter)
  }
}
