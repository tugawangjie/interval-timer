//
//  EngineClockTests.swift
//  IntervalCoreTests
//
//  Purpose: Covers the clock implementations that back the workout engine.
//  Owner: T04 Workout engine
//  Depends on: ManualClock, SystemClock
//  Must not import: n/a
//

import Foundation
import Testing

@testable import IntervalCore

@Test("ManualClock set jumps to an absolute date")
func manualClockSetJumps() {
  let clock = ManualClock()
  let target = Date(timeIntervalSince1970: 5_000)
  clock.set(target)

  #expect(clock.now() == target)
}

@Test("SystemClock reports the current time")
func systemClockIsCurrent() {
  let before = Date()
  let reported = SystemClock().now()

  #expect(reported >= before)
  #expect(reported <= Date())
}
