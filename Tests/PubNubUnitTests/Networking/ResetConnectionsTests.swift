//
//  ResetConnectionsTests.swift
//
//  Copyright (c) PubNub Inc.
//  All rights reserved.
//
//  This source code is licensed under the license found in the
//  LICENSE file in the root directory of this source tree.
//

import Foundation
import XCTest

@testable import PubNubSDK

final class ResetConnectionsTests: XCTestCase {
  // MARK: - HTTPSession

  func test_RequestInFlight_WithRetryPolicy_IsRetriedWithoutDelay() {
    let sentExpect = XCTestExpectation(description: "First attempt sent")
    let responseExpect = XCTestExpectation(description: "Response received")
    let server = StubServer { attempt, _ in
      if attempt == 1 {
        sentExpect.fulfill()
        return .silence
      }
      return .response(200, timeBody)
    }
    let session = HTTPSession(configuration: server.configuration)

    requestTime(from: server, on: session, retriedBy: slowRetry) { result in
      switch result {
      case let .success(response):
        XCTAssertEqual(response.payload.timetoken, 15_643_405_135_132_358)
      case let .failure(error):
        XCTFail("Unexpected error: \(error)")
      }
      responseExpect.fulfill()
    }
    wait(for: [sentExpect], timeout: 2.0)
    session.resetConnections()

    wait(for: [responseExpect], timeout: 2.0)
    XCTAssertEqual(server.paths, ["/time/0", "/time/0"])
  }

  func test_RequestInFlight_WithoutRetryPolicy_FailsWithConnectionLost() {
    let sentExpect = XCTestExpectation(description: "Request sent")
    let responseExpect = XCTestExpectation(description: "Request failed")
    responseExpect.assertForOverFulfill = true
    let server = StubServer { _, _ in
      sentExpect.fulfill()
      return .silence
    }
    let session = HTTPSession(configuration: server.configuration)

    requestTime(from: server, on: session, retriedBy: nil) { result in
      switch result {
      case let .success(response):
        XCTFail("Unexpected response: \(response)")
      case let .failure(error):
        XCTAssertEqual(error.pubNubError?.reason, .connectionLost)
      }
      responseExpect.fulfill()
    }
    wait(for: [sentExpect], timeout: 2.0)
    session.resetConnections()

    wait(for: [responseExpect], timeout: 2.0)
    XCTAssertEqual(server.paths, ["/time/0"])
  }

  func test_RetryWaitingAfterNetworkError_IsMadeAtOnce() {
    let waitingExpect = XCTestExpectation(description: "Retry scheduled")
    let responseExpect = XCTestExpectation(description: "Response received")
    let server = StubServer { attempt, _ in
      attempt == 1 ? .failure(.cannotConnectToHost) : .response(200, timeBody)
    }
    let session = HTTPSession(configuration: server.configuration)
    let retry = ExpectorRetryOperator(waitingExpect, delay: 60, on: session.sessionQueue)

    requestTime(from: server, on: session, retriedBy: retry) { result in
      switch result {
      case let .success(response):
        XCTAssertEqual(response.payload.timetoken, 15_643_405_135_132_358)
      case let .failure(error):
        XCTFail("Unexpected error: \(error)")
      }
      responseExpect.fulfill()
    }
    wait(for: [waitingExpect], timeout: 2.0)
    session.resetConnections()

    wait(for: [responseExpect], timeout: 2.0)
  }

  func test_RetryWaitingAfterResponse_KeepsWaiting() {
    let waitingExpect = XCTestExpectation(description: "Retry scheduled")
    let retriedExpect = XCTestExpectation(description: "Not retried")
    retriedExpect.isInverted = true
    let server = StubServer { attempt, _ in
      if attempt > 1 { retriedExpect.fulfill() }
      return .response(429, Data("{}".utf8))
    }
    let session = HTTPSession(configuration: server.configuration)
    let retry = ExpectorRetryOperator(waitingExpect, delay: 60, on: session.sessionQueue)

    requestTime(from: server, on: session, retriedBy: retry) { _ in }
    wait(for: [waitingExpect], timeout: 2.0)
    session.resetConnections()

    wait(for: [retriedExpect], timeout: 0.5)
  }

  func test_AbandonedSession_WhenInvalidated_LeavesItsReplacementUsable() {
    let server = StubServer { _, _ in .response(200, timeBody) }
    let session = HTTPSession(configuration: server.configuration)
    let abandoned = session.session as? URLSession
    let responseExpect = XCTestExpectation(description: "Response received")

    session.resetConnections()
    session.sessionQueue.sync {
      if let abandoned = abandoned {
        session.delegate?.urlSession(abandoned, didBecomeInvalidWithError: nil)
      }
    }
    requestTime(from: server, on: session, retriedBy: nil) { result in
      switch result {
      case let .success(response):
        XCTAssertEqual(response.payload.timetoken, 15_643_405_135_132_358)
      case let .failure(error):
        XCTFail("Unexpected error: \(error)")
      }
      responseExpect.fulfill()
    }

    wait(for: [responseExpect], timeout: 2.0)
  }

  func test_InvalidatedSession_IsNotReplaced() {
    let session = HTTPSession(configuration: .ephemeral)
    let original = session.session as? URLSession
    session.invalidateAndCancel()

    session.resetConnections()

    session.sessionQueue.sync {
      XCTAssertTrue(original === session.session as? URLSession)
    }
  }

  // MARK: - PubNub

  func test_Subscription_WhenConnectionsAreReset_ContinuesFromItsTimetoken() {
    let pollExpect = XCTestExpectation(description: "Long poll sent")
    let messageExpect = XCTestExpectation(description: "Message received")
    let server = StubServer { attempt, _ in
      switch attempt {
      case 1:
        return .response(200, Data(#"{"t":{"t":"100","r":1},"m":[]}"#.utf8))
      case 2:
        pollExpect.fulfill()
        return .silence
      case 3:
        return .response(200, subscribeMessageBody)
      default:
        return .silence
      }
    }
    let client = PubNub(
      configuration: server.pubNubConfiguration(automaticRetry: slowRetry),
      session: HTTPSession(configuration: server.configuration),
      subscribeSession: HTTPSession(configuration: server.configuration)
    )
    let statuses = Atomic<[ConnectionStatus]>([])
    client.onConnectionStateChange = { status in statuses.lockedWrite { $0.append(status) } }
    let subscription = client.channel("channel").subscription()
    subscription.onMessage = { message in
      XCTAssertEqual(message.payload.stringOptional, "hello")
      messageExpect.fulfill()
    }

    subscription.subscribe()
    wait(for: [pollExpect], timeout: 2.0)
    client.resetConnections()

    wait(for: [messageExpect], timeout: 2.0)
    XCTAssertEqual(Array(server.timetokens.prefix(3)), ["0", "100", "100"])
    XCTAssertFalse(server.paths.contains { $0.hasSuffix("/leave") })
    XCTAssertEqual(statuses.lockedRead { $0 }, [.connected])
  }
}

// MARK: - Fixtures

private let timeBody = Data("[15643405135132358]".utf8)

private let subscribeMessageBody = Data(
  #"{"t":{"t":"200","r":1},"m":[{"a":"1","f":0,"p":{"t":"150","r":1},"k":"sub-key","c":"channel","d":"hello"}]}"#.utf8
)

/// A policy whose delay no test waits for
private let slowRetry = AutomaticRetry(retryLimit: 3, policy: .linear(delay: 60))

private func requestTime(
  from server: StubServer,
  on session: HTTPSession,
  retriedBy requestOperator: RequestOperator?,
  completion: @escaping (Result<EndpointResponse<TimeResponseDecoder.Payload>, Error>) -> Void
) {
  session.route(
    TimeRouter(.time, configuration: server.pubNubConfiguration(automaticRetry: nil)),
    requestOperator: requestOperator,
    responseDecoder: TimeResponseDecoder(),
    completion: completion
  )
}

/// Retries after `delay`, and fulfills its expectation once the session has scheduled the retry
private struct ExpectorRetryOperator: RequestOperator {
  private let expectation: XCTestExpectation
  private let delay: TimeInterval
  private let sessionQueue: DispatchQueue

  init(_ expectation: XCTestExpectation, delay: TimeInterval, on sessionQueue: DispatchQueue) {
    self.expectation = expectation
    self.delay = delay
    self.sessionQueue = sessionQueue
  }

  func retry(
    _: RequestReplaceable,
    for _: SessionReplaceable,
    dueTo _: Error,
    completion: @escaping (Result<TimeInterval, Error>) -> Void
  ) {
    completion(.success(delay))
    // The session handles the result in one block on its serial queue and schedules the retry in a second one
    sessionQueue.async {
      sessionQueue.async { expectation.fulfill() }
    }
  }
}

/// Answers the requests of the sessions made with its `configuration`, without a network
private final class StubServer {
  enum Reply {
    case response(Int, Data)
    case failure(URLError.Code)
    /// Never answers, as a connection that has died without an error
    case silence
  }

  let origin = "\(UUID().uuidString.lowercased()).test"
  private let reply: (_ attempt: Int, URLRequest) -> Reply
  private let requests = Atomic<[URLRequest]>([])

  init(reply: @escaping (_ attempt: Int, URLRequest) -> Reply) {
    self.reply = reply
    StubServerProtocol.servers.lockedWrite { $0[origin] = self }
  }

  var configuration: URLSessionConfiguration {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [StubServerProtocol.self]
    return configuration
  }

  var paths: [String] {
    requests.lockedRead { $0.compactMap { $0.url?.path } }
  }

  var timetokens: [String] {
    requests.lockedRead {
      $0.compactMap { request in
        request.url
          .flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }?
          .queryItems?.first { $0.name == "tt" }?.value
      }
    }
  }

  func pubNubConfiguration(automaticRetry: AutomaticRetry?) -> PubNubConfiguration {
    PubNubConfiguration(
      publishKey: "pub-key",
      subscribeKey: "sub-key",
      userId: "user",
      origin: origin,
      automaticRetry: automaticRetry
    )
  }

  func receive(_ request: URLRequest) -> Reply {
    let attempt = requests.lockedWrite { requests -> Int in
      requests.append(request)
      return requests.count
    }
    return reply(attempt, request)
  }
}

private final class StubServerProtocol: URLProtocol {
  static let servers = Atomic<[String: StubServer]>([:])

  override static func canInit(with _: URLRequest) -> Bool {
    true
  }

  override static func canonicalRequest(for request: URLRequest) -> URLRequest {
    request
  }

  override func startLoading() {
    guard let url = request.url, let server = Self.servers.lockedRead({ $0[url.host ?? ""] }) else {
      client?.urlProtocol(self, didFailWithError: URLError(.cannotFindHost))
      return
    }

    switch server.receive(request) {
    case let .response(status, body):
      if let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil) {
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
      }
      client?.urlProtocol(self, didLoad: body)
      client?.urlProtocolDidFinishLoading(self)
    case let .failure(code):
      client?.urlProtocol(self, didFailWithError: URLError(code))
    case .silence:
      break
    }
  }

  override func stopLoading() {}
}
