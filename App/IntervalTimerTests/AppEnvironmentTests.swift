//
//  AppEnvironmentTests.swift
//  IntervalTimerTests
//
//  Purpose: Checks the environment skeleton wires every service and stubs honor their contracts.
//  Owner: T02 Contracts (plan.md 4.9)
//  Depends on: AppEnvironment, LaunchOptions
//  Must not import: n/a
//

import Foundation
import IntervalCore
import Testing

@testable import IntervalTimer

@MainActor
struct AppEnvironmentTests {
  @Test("The default environment starts with an empty library")
  func defaultEnvironmentHasEmptyLibrary() throws {
    let environment = AppEnvironment.make(launchOptions: LaunchOptions())

    #expect(try environment.routineStore.all().isEmpty)
  }

  @Test("Duplicating a routine that is not saved reports not found")
  func duplicateMissingRoutineThrows() {
    let environment = AppEnvironment.make(launchOptions: LaunchOptions())
    let id = UUID()

    #expect(throws: RoutineStoreError.notFound(id)) {
      try environment.routineStore.duplicate(id: id)
    }
  }
}
