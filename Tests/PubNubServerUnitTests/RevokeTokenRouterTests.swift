//
//  RevokeTokenRouterTests.swift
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

final class RevokeTokenRouterTests: XCTestCase {
  private let configuration = PubNubConfiguration(
    publishKey: "pub-key",
    subscribeKey: "sub-key",
    userId: "server-user"
  )

  func test_RevokeToken_WithToken_BuildsDeleteToTokenPathWithoutBody() throws {
    let router = RevokeTokenRouter(token: "p0F2AkF0Gl_token-1.a", configuration: configuration)

    let request = try router.asURLRequest.get()

    XCTAssertEqual(request.httpMethod, "DELETE")
    XCTAssertEqual(try percentEncodedPath(of: request), "/v3/pam/sub-key/grant/p0F2AkF0Gl_token-1.a")
    XCTAssertNil(request.httpBody)
  }

  func test_RevokeToken_WithClientAuthToken_SendsDefaultQueryItemsWithoutAuth() throws {
    var configuration = configuration
    configuration.authToken = "client-token"
    let router = RevokeTokenRouter(token: "p0F2AkF0Gl_token", configuration: configuration)

    let request = try router.asURLRequest.get()

    let queryItems = try XCTUnwrap(URLComponents(url: try XCTUnwrap(request.url), resolvingAgainstBaseURL: false)?.queryItems)
    XCTAssertEqual(queryItems.map(\.name), ["pnsdk", "uuid"])
    XCTAssertEqual(queryItems.first { $0.name == "uuid" }?.value, "server-user")
  }

  func test_RevokeToken_WithReservedCharactersInToken_EncodesTokenCanonically() throws {
    let router = RevokeTokenRouter(token: "a+b/c=d!~*'() é%", configuration: configuration)

    let request = try router.asURLRequest.get()

    XCTAssertEqual(
      try percentEncodedPath(of: request),
      "/v3/pam/sub-key/grant/a%2Bb%2Fc%3Dd%21%7E%2A%27%28%29%20%C3%A9%25"
    )
  }
}

// MARK: - Validation

extension RevokeTokenRouterTests {
  func test_RevokeToken_WithEmptyToken_FailsWithMissingRequiredParameter() {
    let router = RevokeTokenRouter(token: "", configuration: configuration)

    let error = router.validationError?.pubNubError

    XCTAssertEqual(error?.reason, .missingRequiredParameter)
    XCTAssertEqual(error?.details, ["Revoke Token requires a non-empty Token"])
  }

  func test_RevokeToken_WithEmptyToken_FailsToBuildRequest() {
    let router = RevokeTokenRouter(token: "", configuration: configuration)

    let result = router.asURLRequest

    XCTAssertThrowsError(try result.get()) { error in
      XCTAssertEqual(error.pubNubError?.reason, .missingRequiredParameter)
    }
  }

  func test_RevokeToken_WithMissingSubscribeKey_FailsWithMissingSubscribeKey() {
    let router = RevokeTokenRouter(
      token: "p0F2AkF0Gl_token",
      configuration: PubNubConfiguration(publishKey: "pub-key", subscribeKey: "", userId: "server-user")
    )

    let error = router.validationError?.pubNubError

    XCTAssertEqual(error?.reason, .missingSubscribeKey)
  }
}

// MARK: - Response

extension RevokeTokenRouterTests {
  func test_RevokeToken_WithSuccessResponse_DecodesAcknowledgement() throws {
    let router = RevokeTokenRouter(token: "p0F2AkF0Gl_token", configuration: configuration)
    let response = try makeResponse(
      for: router,
      statusCode: 200,
      body: #"{"status":200,"data":{"message":"Success"},"service":"Access Manager"}"#
    )

    let decoded = GenericServiceResponseDecoder().decode(response: response)

    XCTAssertNoThrow(try decoded.get())
  }

  func test_RevokeToken_WithForbiddenResponse_DecodesForbiddenError() throws {
    let router = RevokeTokenRouter(token: "p0F2AkF0Gl_token", configuration: configuration)
    let response = try makeResponse(
      for: router,
      statusCode: 403,
      body: #"{"status":403,"error":{"message":"Signature mismatch.","source":"authz"},"service":"Access Manager"}"#
    )

    let error = router.decodeError(request: response.request, response: response.response, for: response.payload)

    XCTAssertEqual(error?.reason, .forbidden)
  }
}

// MARK: - Helpers

private extension RevokeTokenRouterTests {
  func percentEncodedPath(of request: URLRequest) throws -> String {
    let url = try XCTUnwrap(request.url)
    return try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false)).percentEncodedPath
  }

  func makeResponse(for router: RevokeTokenRouter, statusCode: Int, body: String) throws -> EndpointResponse<Data> {
    let request = try router.asURLRequest.get()
    let response = try XCTUnwrap(
      HTTPURLResponse(url: try XCTUnwrap(request.url), statusCode: statusCode, httpVersion: nil, headerFields: nil)
    )
    return EndpointResponse(router: router, request: request, response: response, payload: Data(body.utf8))
  }
}
