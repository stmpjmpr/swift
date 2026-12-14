//
//  DataSyncGrant.swift
//
//  Copyright (c) PubNub Inc.
//  All rights reserved.
//
//  This source code is licensed under the license found in the
//  LICENSE file in the root directory of this source tree.
//

import Foundation
import PubNubSDK
import PubNubServerSDK

// MARK: - Grant

/// The permissions a Token authorizing a group of DataSync integration suites grants, all by pattern
struct DataSyncGrant: Hashable {
  let patterns: PubNubServer.TokenResources
  /// Patterns on the DataSync built-in `users` resource type, which `PubNubServer.grantToken` doesn't accept
  let userPatterns: [String: PAMPermission]
  /// The projection each `pn-projections` pattern key reads through; `grantToken` meta can't carry it
  let projectionPatterns: [String: String]

  init(
    patterns: PubNubServer.TokenResources,
    userPatterns: [String: PAMPermission] = [:],
    projectionPatterns: [String: String] = [:]
  ) {
    self.patterns = patterns
    self.userPatterns = userPatterns
    self.projectionPatterns = projectionPatterns
  }

  /// Whether `PubNubServer.grantToken` can issue this grant
  var isGrantTokenInput: Bool {
    userPatterns.isEmpty && projectionPatterns.isEmpty
  }
}

// MARK: - Suite grants

extension DataSyncGrant {
  private static let testPattern = "^\(Constants.prefix).*"
  private static let projectionChannelPattern = "^__admin__\(Constants.prefix).*"
  private static let crud: PAMPermission = [.get, .create, .update, .delete]

  /// Authorizes the DataSync User, Channel, and Membership integration test suites.
  static let userChannelMembership = DataSyncGrant(
    patterns: PubNubServer.TokenResources(
      channels: [testPattern: crud],
      dataSyncMemberships: [testPattern: crud]
    ),
    userPatterns: [testPattern: crud]
  )

  /// Authorizes the DataSync healthcare Entity and Relationship integration test suites.
  static let healthcareAdmin = DataSyncGrant(
    patterns: PubNubServer.TokenResources(
      dataSyncEntities: [testPattern: crud],
      dataSyncRelationships: [testPattern: crud]
    ),
    projectionPatterns: [
      "datasync:entities:\(testPattern)": "admin",
      "datasync:relationships:\(testPattern)": "admin"
    ]
  )

  /// Authorizes the DataSync healthcare suites under the `__default__` projection.
  static let healthcareDefault = DataSyncGrant(
    patterns: PubNubServer.TokenResources(
      dataSyncEntities: [testPattern: crud],
      dataSyncRelationships: [testPattern: crud]
    )
  )

  /// Authorizes subscribing to the DataSync healthcare Entity and Relationship objects.
  static let healthcareSubscribe = DataSyncGrant(
    patterns: PubNubServer.TokenResources(channels: [projectionChannelPattern: .read])
  )

  /// Authorizes subscribing to the DataSync built-in User, Channel, and Membership objects.
  ///
  /// Built-in objects publish their events on a channel named after the object itself, unlike
  /// custom entities and relationships, which use their `__<projection>__<id>` channel.
  static let userChannelMembershipSubscribe = DataSyncGrant(
    patterns: PubNubServer.TokenResources(channels: [testPattern: .read])
  )
}
