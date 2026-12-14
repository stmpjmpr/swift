//
//  RequestSigner.swift
//
//  Copyright (c) PubNub Inc.
//  All rights reserved.
//
//  This source code is licensed under the license found in the
//  LICENSE file in the root directory of this source tree.
//

import CryptoKit
import Foundation
import PubNubSDK

/// Adds a `timestamp` and a `v2` Signature to a request, computed with the Secret Key.
///
/// As a `RequestOperator`, it signs each request at the moment it is mutated. Retries rebuild and mutate
/// the request again, so every attempt carries a fresh `timestamp` and Signature.
struct RequestSigner: RequestOperator {
  /// The Publish Key that the string to sign carries
  let publishKey: String
  /// The Secret Key that keys the HMAC
  let secretKey: String
  /// The clock that supplies the `timestamp` when a request is mutated
  let now: () -> Date

  init(publishKey: String, secretKey: String, now: @escaping () -> Date = Date.init) {
    self.publishKey = publishKey
    self.secretKey = secretKey
    self.now = now
  }

  func mutate(
    _ urlRequest: URLRequest,
    for _: SessionReplaceable,
    completion: @escaping (Result<URLRequest, Error>) -> Void
  ) {
    completion(Result { try signed(urlRequest, timestamp: Int(now().timeIntervalSince1970)) })
  }

  /// Returns `request` with a `timestamp` query item and the `signature` computed over the result.
  ///
  /// Requests for `/time` are returned unchanged, matching the JavaScript SDK.
  ///
  /// - Parameters:
  ///   - request: The request exactly as it will be sent
  ///   - timestamp: Unix time in whole seconds
  /// - Throws: A `PubNubError` with the `.requestMutatorFailure` reason if the request has no valid URL
  func signed(_ request: URLRequest, timestamp: Int) throws -> URLRequest {
    guard let url = request.url, var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
      throw PubNubError(.requestMutatorFailure, additional: ["Unable to sign a request without a valid URL"])
    }

    let path = components.percentEncodedPath
    if path.hasPrefix("/time") {
      return request
    }

    var queryItems = components.percentEncodedQueryItems ?? []
    queryItems.append(URLQueryItem(name: "timestamp", value: String(timestamp)))

    // Publish is signed as GET without a body, whatever its method, matching the JavaScript SDK
    let method = path.hasPrefix("/publish") ? "GET" : request.httpMethod ?? "GET"
    let stringToSign = [
      method,
      publishKey,
      path,
      Self.canonicalQuery(from: queryItems)
    ].joined(separator: "\n") + "\n" + Self.signedBody(of: request, method: method)

    queryItems.append(URLQueryItem(name: "signature", value: signature(for: stringToSign)))
    components.percentEncodedQueryItems = queryItems

    guard let signedURL = components.url else {
      throw PubNubError(.requestMutatorFailure, additional: ["Unable to build the signed request URL"])
    }

    var signedRequest = request
    signedRequest.url = signedURL
    return signedRequest
  }

  /// The `v2` Signature of `stringToSign`: `v2.` and the URL-safe base64 HMAC-SHA256, without padding.
  func signature(for stringToSign: String) -> String {
    let key = SymmetricKey(data: Data(secretKey.utf8))
    let digest = HMAC<SHA256>.authenticationCode(for: Data(stringToSign.utf8), using: key)
    let base64 = Data(digest).base64EncodedString()
      .replacingOccurrences(of: "+", with: "-")
      .replacingOccurrences(of: "/", with: "_")
      .replacingOccurrences(of: "=", with: "")

    return "v2.\(base64)"
  }
}

// MARK: - Body

private extension RequestSigner {
  /// Methods whose body is part of the string to sign
  static let methodsWithSignedBody: Set<String> = ["POST", "PATCH", "PUT"]

  static func signedBody(of request: URLRequest, method: String) -> String {
    guard methodsWithSignedBody.contains(method), let body = request.httpBody else {
      return ""
    }
    return String(decoding: body, as: UTF8.self)
  }
}

// MARK: - Canonical Query

private extension RequestSigner {
  /// Characters the canonical Access Manager encoding leaves unencoded
  static let unreservedCharacters = CharacterSet(
    charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_."
  )

  /// Query items decoded, re-encoded canonically, sorted by key in byte order and joined with `&`.
  static func canonicalQuery(from percentEncodedItems: [URLQueryItem]) -> String {
    percentEncodedItems
      .map { item in
        let name = item.name.removingPercentEncoding ?? item.name
        let value = item.value.map { $0.removingPercentEncoding ?? $0 } ?? ""
        return (name: name, value: canonicallyEncoded(value))
      }
      .sorted { lhs, rhs in
        lhs.name == rhs.name
          ? lhs.value.utf8.lexicographicallyPrecedes(rhs.value.utf8)
          : lhs.name.utf8.lexicographicallyPrecedes(rhs.name.utf8)
      }
      .map { "\($0.name)=\($0.value)" }
      .joined(separator: "&")
  }

  static func canonicallyEncoded(_ value: String) -> String {
    value.addingPercentEncoding(withAllowedCharacters: unreservedCharacters) ?? value
  }
}
