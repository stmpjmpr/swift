//
//  grant-token.swift
//
//  Copyright (c) PubNub Inc.
//  All rights reserved.
//
//  This source code is licensed under the license found in the
//  LICENSE file in the root directory of this source tree.
//

// snippet.import
import PubNubSDK
import PubNubServerSDK

// snippet.end

// snippet.hide
let server = PubNubServer(
  configuration: PubNubConfiguration(
    publishKey: "demo",
    subscribeKey: "demo",
    userId: "myUniqueUserId"
  ),
  secretKey: "mySecretKey"
)
// snippet.show

// snippet.grant-token
// Issues a Token, valid for 15 minutes, that only the User ID "thomas_anderson" may use
server.grantToken(
  ttl: 15,
  authorizedUserId: "thomas_anderson",
  resources: PubNubServer.TokenResources(
    channels: ["channel-a": [.read, .write]],
    groups: ["channel-group-b": .read],
    uuids: ["uuid-c": [.get, .update]]
  ),
  patterns: PubNubServer.TokenResources(
    channels: ["room-.*": .read]
  ),
  meta: ["role": "moderator"]
) { result in
  switch result {
  case let .success(token):
    // Hand the Token to the client, which sets it with `pubnub.set(token:)`
    print("Granted Token: \(token)")
  case let .failure(error):
    print("Grant Token failed: \(error.localizedDescription)")
  }
}
// snippet.end
