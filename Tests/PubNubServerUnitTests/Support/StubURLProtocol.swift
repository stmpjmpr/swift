//
//  StubURLProtocol.swift
//
//  Copyright (c) PubNub Inc.
//  All rights reserved.
//
//  This source code is licensed under the license found in the
//  LICENSE file in the root directory of this source tree.
//

import Foundation
import PubNubSDK

/// Answers every request of a session made by ``makeStubSession(statusCode:body:)`` without touching the network.
///
/// The canned answer travels in the session's additional headers, so the stub holds no state of its own.
final class StubURLProtocol: URLProtocol {
  fileprivate static let statusCodeHeader = "X-Stub-Status-Code"
  fileprivate static let bodyHeader = "X-Stub-Body"

  override static func canInit(with request: URLRequest) -> Bool {
    true
  }

  override static func canonicalRequest(for request: URLRequest) -> URLRequest {
    request
  }

  override func startLoading() {
    guard
      let url = request.url,
      let statusCode = request.value(forHTTPHeaderField: Self.statusCodeHeader).flatMap(Int.init),
      let response = HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: nil, headerFields: nil)
    else {
      client?.urlProtocol(self, didFailWithError: URLError(.badURL))
      return
    }

    client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
    client?.urlProtocol(self, didLoad: Data((request.value(forHTTPHeaderField: Self.bodyHeader) ?? "").utf8))
    client?.urlProtocolDidFinishLoading(self)
  }

  override func stopLoading() {}
}

/// Creates a session that answers every request with `statusCode` and the single-line `body`
func makeStubSession(statusCode: Int, body: String) -> HTTPSession {
  let configuration = URLSessionConfiguration.ephemeral
  configuration.protocolClasses = [StubURLProtocol.self]
  configuration.httpAdditionalHeaders = [StubURLProtocol.statusCodeHeader: String(statusCode), StubURLProtocol.bodyHeader: body]

  return HTTPSession(configuration: configuration)
}
