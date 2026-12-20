//
//  ScaffoldTests.swift
//  IntervalTimerTests
//
//  Purpose: Proves the app unit test layer runs.
//  Owner: T01 Scaffold (plan.md 3)
//  Depends on: IntervalCoreInfo
//  Must not import: n/a
//

import IntervalCore
import Testing

@testable import IntervalTimer

@Test func appLinksCorePackage() {
  #expect(IntervalCoreInfo.moduleName == "IntervalCore")
}
