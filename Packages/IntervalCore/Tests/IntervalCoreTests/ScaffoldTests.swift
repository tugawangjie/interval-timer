//
//  ScaffoldTests.swift
//  IntervalCoreTests
//
//  Purpose: Proves the core test layer runs.
//  Owner: T01 Scaffold (plan.md 3)
//  Depends on: IntervalCoreInfo
//  Must not import: n/a
//

import Testing

@testable import IntervalCore

@Test func coreModuleNameIsStable() {
  #expect(IntervalCoreInfo.moduleName == "IntervalCore")
}
