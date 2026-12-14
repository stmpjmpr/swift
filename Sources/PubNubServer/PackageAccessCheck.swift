//
//  PackageAccessCheck.swift
//
//  Copyright (c) PubNub Inc.
//  All rights reserved.
//
//  This source code is licensed under the license found in the
//  LICENSE file in the root directory of this source tree.
//

import PubNubSDK

/// Placeholder that makes the Server SDK use a `package` declaration of the Core SDK.
///
/// It proves that `package` access compiles on every build system (ADR-0002).
/// Remove it once the first real Server SDK type uses a `package` declaration.
enum PackageAccessCheck {
  static func error(_ reason: PubNubError.Reason) -> PubNubError {
    PubNubError(reason)
  }
}
