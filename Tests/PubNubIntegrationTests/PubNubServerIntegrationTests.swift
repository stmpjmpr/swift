//
//  PubNubServerIntegrationTests.swift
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

final class PubNubServerIntegrationTests: XCTestCase {
  func test_Publish_FromServerClientOnSignatureEnforcingKeyset_ReturnsTimetoken() throws {
    let publishExpect = XCTestExpectation(description: "Publish response")
    let credentials = DataSyncTestCredentials(bundle: Bundle(for: PubNubServerIntegrationTests.self))
    let server = PubNubServer(configuration: makeConfiguration(from: credentials), secretKey: credentials.secretKey)
    let channel = randomString()

    defer {
      waitForCompletion {
        server.pubnub.deleteMessageHistory(from: channel, completion: $0)
      }
    }

    server.pubnub.publish(channel: channel, message: "signed publish") { result in
      switch result {
      case let .success(timetoken):
        XCTAssertGreaterThan(timetoken, 0)
      case let .failure(error):
        XCTFail("Unexpected error: \(error)")
      }
      publishExpect.fulfill()
    }

    wait(for: [publishExpect], timeout: 10.0)
  }

  func test_Publish_FromServerClientWithAllLogLevels_NeverLogsSecretKey() throws {
    let publishExpect = XCTestExpectation(description: "Publish response")
    let credentials = DataSyncTestCredentials(bundle: Bundle(for: PubNubServerIntegrationTests.self))
    let logWriter = MockLogWriter()
    let server = PubNubServer(
      configuration: makeConfiguration(from: credentials),
      secretKey: credentials.secretKey,
      logger: PubNubLogger(levels: .all, writers: [logWriter])
    )
    let channel = randomString()

    defer {
      waitForCompletion {
        server.pubnub.deleteMessageHistory(from: channel, completion: $0)
      }
    }

    server.pubnub.publish(channel: channel, message: "signed publish") { result in
      switch result {
      case .success:
        break
      case let .failure(error):
        XCTFail("Unexpected error: \(error)")
      }
      publishExpect.fulfill()
    }

    wait(for: [publishExpect], timeout: 10.0)

    XCTAssertFalse(logWriter.messages.isEmpty)
    XCTAssertFalse(logWriter.messages.contains { $0.contains(credentials.secretKey) })
  }

  func test_GrantToken_WithChannelsGroupsAndUserIds_ParsesBackWithSamePermissions() throws {
    let grantExpect = XCTestExpectation(description: "Grant Token response")
    let credentials = DataSyncTestCredentials(bundle: Bundle(for: PubNubServerIntegrationTests.self))
    let server = PubNubServer(configuration: makeConfiguration(from: credentials), secretKey: credentials.secretKey)
    let authorizedUserId = randomString()
    let channel = randomString()
    let channelGroup = randomString()
    let userId = randomString()
    let channelPattern = "^\(randomString())-.*"

    server.grantToken(
      ttl: 15,
      authorizedUserId: authorizedUserId,
      resources: PubNubServer.TokenResources(
        channels: [channel: [.read, .write, .join]],
        groups: [channelGroup: [.read, .manage]],
        uuids: [userId: [.get, .update, .delete]]
      ),
      patterns: PubNubServer.TokenResources(channels: [channelPattern: .read]),
      meta: ["role": "moderator", "level": 3]
    ) { result in
      switch result {
      case let .success(token):
        let parsed = server.pubnub.parse(token: token)
        XCTAssertEqual(parsed?.ttl, 15)
        XCTAssertEqual(parsed?.authorizedUUID, authorizedUserId)
        XCTAssertEqual(parsed?.meta, ["role": "moderator", "level": 3])
        XCTAssertEqual(parsed?.resources.channels, [channel: [.read, .write, .join]])
        XCTAssertEqual(parsed?.resources.groups, [channelGroup: [.read, .manage]])
        XCTAssertEqual(parsed?.resources.uuids, [userId: [.get, .update, .delete]])
        XCTAssertEqual(parsed?.patterns.channels, [channelPattern: .read])
        XCTAssertEqual(parsed?.patterns.groups, [:])
        XCTAssertEqual(parsed?.patterns.uuids, [:])
      case let .failure(error):
        XCTFail("Unexpected error: \(error)")
      }
      grantExpect.fulfill()
    }

    wait(for: [grantExpect], timeout: 10.0)
  }
}

// MARK: - Helpers

private extension PubNubServerIntegrationTests {
  /// A configuration with no Auth Key or Token, so only the Signature authorizes its requests
  func makeConfiguration(from credentials: DataSyncTestCredentials) -> PubNubConfiguration {
    PubNubConfiguration(
      publishKey: credentials.publishKey,
      subscribeKey: credentials.subscribeKey,
      userId: randomString(),
      origin: credentials.origin
    )
  }
}
