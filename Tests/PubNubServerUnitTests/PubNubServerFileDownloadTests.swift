//
//  PubNubServerFileDownloadTests.swift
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

final class PubNubServerFileDownloadTests: XCTestCase {
  func test_GenerateFileDownloadURL_FromServerClient_AddsTimestampThenSignature() throws {
    let server = PubNubServer(
      configuration: PubNubConfiguration(publishKey: "pub-c-key", subscribeKey: "sub-c-key", userId: "user"),
      secretKey: "sec-c-test-only-not-a-real-key"
    )

    let url = try server.pubnub.generateFileDownloadURL(channel: "channel", fileId: "file-id", filename: "name.txt")

    let components = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
    XCTAssertEqual(components.percentEncodedPath, "/v1/files/sub-c-key/channels/channel/files/file-id/name.txt")
    XCTAssertEqual(components.queryItems?.map(\.name), ["pnsdk", "uuid", "timestamp", "signature"])
    XCTAssertTrue(try XCTUnwrap(components.queryItems?.last?.value).hasPrefix("v2."))
  }
}
