//
//  PubNubAppendedRequestOperatorTests.swift
//
//  Copyright (c) PubNub Inc.
//  All rights reserved.
//
//  This source code is licensed under the license found in the
//  LICENSE file in the root directory of this source tree.
//

import XCTest
@testable import PubNubSDK

final class PubNubAppendedRequestOperatorTests: XCTestCase {
  func test_InitAppendingRequestOperator_WithAutomaticRetry_RunsOperatorLastOnRESTSession() throws {
    let config = PubNubConfiguration(
      publishKey: "FakeTestString",
      subscribeKey: "FakeTestString",
      userId: "testUserId",
      automaticRetry: .default
    )
    let appendedOperator = StubRequestOperator()

    let pubnub = PubNub(configuration: config, appendingRequestOperator: appendedOperator)

    let chain = try XCTUnwrap(pubnub.networkSession.defaultRequestOperator as? MultiplexRequestOperator)
    XCTAssertTrue(chain.operators.first is AutomaticRetry)
    XCTAssertEqual(chain.operators.last as? StubRequestOperator, appendedOperator)
  }

  func test_InitAppendingRequestOperator_WhenSubscribing_RunsOperatorAfterInstanceIdOnSubscribeRequest() throws {
    let appendedOperator = MockFailingRequestOperator()
    let subscribeExpect = appendedOperator.expectRequest(pathContaining: "/v2/subscribe/")
    let pubnub = PubNub(configuration: makeInstanceIdConfig(), appendingRequestOperator: appendedOperator)

    pubnub.subscribe(to: ["test-channel"])

    wait(for: [subscribeExpect], timeout: 1.0)
    let request = try XCTUnwrap(appendedOperator.firstRequest(pathContaining: "/v2/subscribe/"))
    XCTAssertEqual(try queryValue(named: "instanceid", in: request), pubnub.instanceID.uuidString)
  }

  func test_InitAppendingRequestOperator_WhenSubscribing_RunsOperatorAfterInstanceIdOnHeartbeatRequest() throws {
    let appendedOperator = MockFailingRequestOperator()
    let heartbeatExpect = appendedOperator.expectRequest(pathContaining: "/heartbeat")
    let pubnub = PubNub(configuration: makeInstanceIdConfig(), appendingRequestOperator: appendedOperator)

    pubnub.subscribe(to: ["test-channel"])

    wait(for: [heartbeatExpect], timeout: 1.0)
    let request = try XCTUnwrap(appendedOperator.firstRequest(pathContaining: "/heartbeat"))
    XCTAssertEqual(try queryValue(named: "instanceid", in: request), pubnub.instanceID.uuidString)
  }

  func test_InitAppendingRequestOperator_WhenUnsubscribing_RunsOperatorAfterInstanceIdOnLeaveRequest() throws {
    let appendedOperator = MockFailingRequestOperator()
    let leaveExpect = appendedOperator.expectRequest(pathContaining: "/leave")
    let pubnub = PubNub(configuration: makeInstanceIdConfig(), appendingRequestOperator: appendedOperator)
    pubnub.subscribe(to: ["test-channel"])

    pubnub.unsubscribe(from: ["test-channel"])

    wait(for: [leaveExpect], timeout: 1.0)
    let request = try XCTUnwrap(appendedOperator.firstRequest(pathContaining: "/leave"))
    XCTAssertEqual(try queryValue(named: "instanceid", in: request), pubnub.instanceID.uuidString)
  }

  func test_GenerateFileDownloadURL_FromClientWithAppendedSigner_ReturnsSignedURL() throws {
    let signer = StubRequestSigner(appending: URLQueryItem(name: "signature", value: "stub-signature"))
    let pubnub = PubNub(configuration: makeFilesConfig(), appendingRequestOperator: signer)

    let url = try pubnub.generateFileDownloadURL(channel: "test-channel", fileId: "test-file-id", filename: "test.txt")

    XCTAssertEqual(
      url.absoluteString,
      "https://ps.pndsn.com/v1/files/sub-key/channels/test-channel/files/test-file-id/test.txt?" +
      "pnsdk=\(Constant.pnSDKQueryParameterValue)&uuid=testUserId&signature=stub-signature"
    )
  }

  func test_GenerateFileDownloadURL_FromClientWithAppendedNonSigningOperator_ReturnsUnsignedURL() throws {
    let pubnub = PubNub(configuration: makeFilesConfig(), appendingRequestOperator: StubRequestOperator())

    let url = try pubnub.generateFileDownloadURL(channel: "test-channel", fileId: "test-file-id", filename: "test.txt")

    XCTAssertEqual(
      url.absoluteString,
      "https://ps.pndsn.com/v1/files/sub-key/channels/test-channel/files/test-file-id/test.txt?" +
      "pnsdk=\(Constant.pnSDKQueryParameterValue)&uuid=testUserId"
    )
  }

  func test_GenerateFileDownloadURL_WhenAppendedSignerFails_ThrowsSignerError() throws {
    let signer = StubRequestSigner(failing: PubNubError(.requestMutatorFailure))
    let pubnub = PubNub(configuration: makeFilesConfig(), appendingRequestOperator: signer)

    XCTAssertThrowsError(
      try pubnub.generateFileDownloadURL(channel: "test-channel", fileId: "test-file-id", filename: "test.txt")
    ) { error in
      XCTAssertEqual(error.pubNubError?.reason, .requestMutatorFailure)
    }
  }

  func test_Download_FromClientWithAppendedSigner_StartsTaskForSignedURL() throws {
    let downloadExpect = XCTestExpectation(description: "Download response")
    let signer = StubRequestSigner(appending: URLQueryItem(name: "signature", value: "stub-signature"))
    let pubnub = PubNub(configuration: makeFilesConfig(), appendingRequestOperator: signer)
    let fileSession = try makeFileSession(downloading: "downloaded contents")
    pubnub.fileURLSession = fileSession
    let file = makeRemoteFile()

    defer { try? FileManager.default.removeItem(at: file.fileURL) }

    pubnub.download(file: file, toFileURL: file.fileURL) { result in
      switch result {
      case let .success(response):
        XCTAssertEqual(try? String(contentsOf: response.file.fileURL, encoding: .utf8), "downloaded contents")
      case let .failure(error):
        XCTFail("Unexpected error: \(error)")
      }
      downloadExpect.fulfill()
    }

    wait(for: [downloadExpect], timeout: 1.0)
    XCTAssertEqual(
      fileSession.downloadTaskURLs.map(\.absoluteString),
      [
        "https://ps.pndsn.com/v1/files/sub-key/channels/test-channel/files/test-file-id/test.txt?" +
        "pnsdk=\(Constant.pnSDKQueryParameterValue)&uuid=testUserId&signature=stub-signature"
      ]
    )
  }

  func test_Download_FromClientWithoutAppendedOperator_StartsTaskForUnsignedURL() throws {
    let downloadExpect = XCTestExpectation(description: "Download response")
    let fileSession = try makeFileSession(downloading: "downloaded contents")
    let pubnub = PubNub(configuration: makeFilesConfig(), fileSession: fileSession)
    let file = makeRemoteFile()

    defer { try? FileManager.default.removeItem(at: file.fileURL) }

    pubnub.download(file: file, toFileURL: file.fileURL) { result in
      switch result {
      case let .success(response):
        XCTAssertEqual(try? String(contentsOf: response.file.fileURL, encoding: .utf8), "downloaded contents")
      case let .failure(error):
        XCTFail("Unexpected error: \(error)")
      }
      downloadExpect.fulfill()
    }

    wait(for: [downloadExpect], timeout: 1.0)
    XCTAssertEqual(
      fileSession.downloadTaskURLs.map(\.absoluteString),
      [
        "https://ps.pndsn.com/v1/files/sub-key/channels/test-channel/files/test-file-id/test.txt?" +
        "pnsdk=\(Constant.pnSDKQueryParameterValue)&uuid=testUserId"
      ]
    )
  }

  func test_Download_WhenAppendedSignerFails_CompletesWithSignerErrorWithoutStartingTask() throws {
    let downloadExpect = XCTestExpectation(description: "Download response")
    let signer = StubRequestSigner(failing: PubNubError(.requestMutatorFailure))
    let pubnub = PubNub(configuration: makeFilesConfig(), appendingRequestOperator: signer)
    let fileSession = try makeFileSession(downloading: "downloaded contents")
    pubnub.fileURLSession = fileSession
    let file = makeRemoteFile()

    pubnub.download(
      file: file,
      toFileURL: file.fileURL,
      downloadTask: { _ in XCTFail("Unexpected download task") },
      completion: { result in
        switch result {
        case .success:
          XCTFail("Unexpected success")
        case let .failure(error):
          XCTAssertEqual(error.pubNubError?.reason, .requestMutatorFailure)
        }
        downloadExpect.fulfill()
      }
    )

    wait(for: [downloadExpect], timeout: 1.0)
    XCTAssertEqual(fileSession.downloadTaskURLs, [])
  }

  func test_Download_WithResumeDataFromClientWithFailingSigner_ResumesWithoutSigning() throws {
    let downloadExpect = XCTestExpectation(description: "Download response")
    let signer = StubRequestSigner(failing: PubNubError(.requestMutatorFailure))
    let pubnub = PubNub(configuration: makeFilesConfig(), appendingRequestOperator: signer)
    pubnub.fileURLSession = try makeFileSession(downloading: "resumed contents")
    let file = makeRemoteFile()

    defer { try? FileManager.default.removeItem(at: file.fileURL) }

    pubnub.download(file: file, toFileURL: file.fileURL, resumeData: Data("resume data".utf8)) { result in
      switch result {
      case let .success(response):
        XCTAssertEqual(try? String(contentsOf: response.file.fileURL, encoding: .utf8), "resumed contents")
      case let .failure(error):
        XCTFail("Unexpected error: \(error)")
      }
      downloadExpect.fulfill()
    }

    wait(for: [downloadExpect], timeout: 1.0)
  }
}

// MARK: - Helpers

private extension PubNubAppendedRequestOperatorTests {
  func makeInstanceIdConfig() -> PubNubConfiguration {
    PubNubConfiguration(
      publishKey: "FakeTestString",
      subscribeKey: "FakeTestString",
      userId: "testUserId",
      useInstanceId: true,
      automaticRetry: nil
    )
  }

  func makeFilesConfig() -> PubNubConfiguration {
    PubNubConfiguration(publishKey: "pub-key", subscribeKey: "sub-key", userId: "testUserId")
  }

  /// A remote `test.txt` on `test-channel`, to be downloaded to a unique temporary location
  func makeRemoteFile() -> PubNubLocalFileBase {
    PubNubLocalFileBase(
      channel: "test-channel",
      fileId: "test-file-id",
      filename: "test.txt",
      size: 0,
      contentType: nil,
      fileURL: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    )
  }

  /// A file session whose one download task succeeds with a file holding `contents`
  func makeFileSession(downloading contents: String) throws -> MockURLSession {
    let location = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try Data(contents.utf8).write(to: location)
    let task = MockURLSessionDownloadTask(identifier: 1, response: HTTPURLResponse(statusCode: 200), url: location)
    return MockURLSession(tasks: [task])
  }

  func queryValue(named name: String, in request: URLRequest) throws -> String? {
    let url = try XCTUnwrap(request.url)
    let components = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
    return components.queryItems?.first { $0.name == name }?.value
  }
}

/// Records every request it receives, then fails it so that nothing reaches the network
private final class MockFailingRequestOperator: RequestOperator {
  private struct MutationRefused: Error {}

  private let lock = NSLock()
  private var requests: [URLRequest] = []
  private var pendingExpectations: [(pathMarker: String, expectation: XCTestExpectation)] = []

  func expectRequest(pathContaining pathMarker: String) -> XCTestExpectation {
    let expectation = XCTestExpectation(description: "Request with path containing \(pathMarker)")
    lock.synchronize { pendingExpectations.append((pathMarker, expectation)) }
    return expectation
  }

  func firstRequest(pathContaining pathMarker: String) -> URLRequest? {
    lock.synchronize { requests.first { $0.url?.path.contains(pathMarker) ?? false } }
  }

  func mutate(
    _ urlRequest: URLRequest,
    for _: SessionReplaceable,
    completion: @escaping (Result<URLRequest, Error>) -> Void
  ) {
    let path = urlRequest.url?.path ?? ""
    let matched = lock.synchronize {
      requests.append(urlRequest)
      let matched = pendingExpectations.filter { path.contains($0.pathMarker) }
      pendingExpectations.removeAll { path.contains($0.pathMarker) }
      return matched
    }
    matched.forEach { $0.expectation.fulfill() }
    completion(.failure(MutationRefused()))
  }
}

/// Signs a request by appending a fixed query item, or fails with a fixed error
private struct StubRequestSigner: RequestOperator, SynchronousRequestSigner {
  private let result: Result<URLQueryItem, Error>

  init(appending queryItem: URLQueryItem) {
    result = .success(queryItem)
  }

  init(failing error: Error) {
    result = .failure(error)
  }

  func signed(_ request: URLRequest) throws -> URLRequest {
    var signedRequest = request
    signedRequest.url = request.url?.appendingQueryItems([try result.get()])
    return signedRequest
  }
}
