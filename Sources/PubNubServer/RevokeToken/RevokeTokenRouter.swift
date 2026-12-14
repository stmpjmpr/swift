//
//  RevokeTokenRouter.swift
//
//  Copyright (c) PubNub Inc.
//  All rights reserved.
//
//  This source code is licensed under the license found in the
//  LICENSE file in the root directory of this source tree.
//

import Foundation
import PubNubSDK

/// Builds the Revoke Token request: `DELETE /v3/pam/{subscribeKey}/grant/{token}` with no body.
///
/// The Token is percent-encoded in the path with the canonical Access Manager encoding.
struct RevokeTokenRouter: AutomaticRetryExemptRouter {
  let token: String
  let configuration: RouterConfiguration

  // Access Manager has no `PubNubService` case, and adding one would change the Core SDK's public API
  var service: PubNubService { .unknown }
  var category: String { "Revoke Token" }
  var method: HTTPMethod { .delete }
  // `.none` keeps the client's own Auth Key or Token out of the request
  var pamVersion: PAMVersionRequirement { .none }

  /// The path as sent, with the Token percent-encoded
  var path: Result<String, Error> {
    .success("\(grantPath)/\(token.accessManagerEncoded)")
  }

  var queryItems: Result<[URLQueryItem], Error> {
    .success(defaultQueryItems)
  }

  var validationErrorDetail: String? {
    token.isEmpty ? Self.emptyTokenMessage : nil
  }

  // The Core SDK's URL building percent-encodes the path itself, which would encode the `%` of an
  // encoded Token again. It builds the URL up to the grant path, and the encoded Token is appended to that.
  var asURL: Result<URL, Error> {
    if let error = validationError {
      return .failure(error)
    }

    return GrantPathRouter(configuration: configuration, path: .success(grantPath), queryItems: queryItems).asURL
      .flatMap { grantURL in
        guard var components = URLComponents(url: grantURL, resolvingAgainstBaseURL: false) else {
          return .failure(URLConvertibleError.urlComponents)
        }
        components.percentEncodedPath += "/\(token.accessManagerEncoded)"
        return components.asURL
      }
  }
}

private extension RevokeTokenRouter {
  static let emptyTokenMessage = "Revoke Token requires a non-empty Token"

  var grantPath: String {
    "/v3/pam/\(configuration.subscribeKey)/grant"
  }
}

/// Supplies the Core SDK's scheme, origin and query encoding for ``RevokeTokenRouter/asURL``
private struct GrantPathRouter: HTTPRouter {
  let configuration: RouterConfiguration
  let path: Result<String, Error>
  let queryItems: Result<[URLQueryItem], Error>

  var service: PubNubService { .unknown }
  var category: String { "Revoke Token" }
  var keysRequired: PNKeyRequirement { .none }
  var pamVersion: PAMVersionRequirement { .none }
}
