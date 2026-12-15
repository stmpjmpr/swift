//
//  PubNubServer.swift
//
//  Copyright (c) PubNub Inc.
//  All rights reserved.
//
//  This source code is licensed under the license found in the
//  LICENSE file in the root directory of this source tree.
//

import Foundation
import PubNubSDK

/// A PubNub client that holds a Secret Key and signs its requests.
///
/// Create a `PubNubServer` when you need to work with a keyset that requires Signatures. Use ``pubnub``
/// for every operation; it works exactly like a `PubNub` client, except that every request it sends, including
/// subscribe, heartbeat and leave requests, carries a `timestamp` and a Signature computed with the Secret Key.
/// Requests to the `/time` endpoint aren't signed.
///
/// The Signature covers the body of a POST, PATCH or PUT request as UTF-8 text, except for publish requests,
/// which are signed without their body. A request whose signed body isn't valid UTF-8 fails with
/// `PubNubError.Reason.requestMutatorFailure` before it is sent.
///
/// - Important: A request that you send with a custom session, by passing a `PubNub.RequestConfiguration`
///   whose `customSession` is set, bypasses Signing and isn't signed.
/// - Warning: The Secret Key grants full access to the keyset. Keep it on your servers or in trusted internal
///   tools, and never ship it in an app you distribute to end users.
public struct PubNubServer {
  /// The client that sends signed requests; use it for every PubNub operation.
  public let pubnub: PubNub
  /// Whether the client was created with a non-empty Secret Key; Access Manager requests fail early without one
  let secretKeyExists: Bool

  /// Creates a server client that signs its requests with a Secret Key.
  ///
  /// The client doesn't log the Secret Key at any log level.
  ///
  /// - Parameters:
  ///   - configuration: The configuration of the client. Its Publish Key is part of every Signature.
  ///   - secretKey: The Secret Key of the keyset. If it's empty,
  ///     ``grantToken(ttl:authorizedUserId:resources:patterns:meta:custom:completion:)`` and
  ///     ``revokeToken(_:custom:completion:)`` fail before sending any request. Other requests are still
  ///     sent, signed with the empty key, and a keyset that requires Signatures rejects them.
  ///   - logger: The logger that receives the client's log messages.
  public init(
    configuration: PubNubConfiguration,
    secretKey: String,
    logger: PubNubLogger = PubNubLogger.defaultLogger()
  ) {
    let signer = RequestSigner(publishKey: configuration.publishKey ?? "", secretKey: secretKey)
    pubnub = PubNub(configuration: configuration, logger: logger, appendingRequestOperator: signer)
    secretKeyExists = !secretKey.isEmpty
  }
}
