//
//  MockSessionStream.swift
//
//  Copyright (c) PubNub Inc.
//  All rights reserved.
//
//  This source code is licensed under the license found in the
//  LICENSE file in the root directory of this source tree.
//

import Foundation
import PubNubSDK

/// Records how many times a session retries a request
final class MockSessionStream: SessionStream {
  let uuid = UUID()

  private let lock = NSLock()
  private var recordedRetryCount = 0

  var retryCount: Int {
    lock.lock()
    defer { lock.unlock() }
    return recordedRetryCount
  }

  func emitRequestIsRetrying(_: RequestReplaceable) {
    lock.lock()
    defer { lock.unlock() }
    recordedRetryCount += 1
  }

  func emitURLSession(_: URLSession, didReceive _: URLAuthenticationChallenge) {}
}
