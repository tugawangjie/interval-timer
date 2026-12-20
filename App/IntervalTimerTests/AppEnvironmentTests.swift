//
//  AppEnvironmentTests.swift
//  IntervalTimerTests
//
//  Purpose: Checks the environment wires every service and the test-hook fakes honor their contracts.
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
  /// `-uiTesting` without `-storeURL` keeps the store in memory, so these tests never touch real data.
  private static let inMemoryOptions = LaunchOptions(arguments: ["-uiTesting"])

  @Test("A first launch seeds the sample routine")
  func firstLaunchSeedsSample() throws {
    let environment = AppEnvironment.make(launchOptions: Self.inMemoryOptions)

    #expect(try environment.routineStore.all().map(\.name) == ["Jump Rope HIIT"])
  }

  @Test("-skipSample starts with an empty library")
  func skipSampleStartsEmpty() throws {
    let options = LaunchOptions(arguments: ["-uiTesting", "-skipSample"])
    let environment = AppEnvironment.make(launchOptions: options)

    #expect(try environment.routineStore.all().isEmpty)
  }

  @Test("Duplicating a routine that is not saved reports not found")
  func duplicateMissingRoutineThrows() {
    let environment = AppEnvironment.make(launchOptions: Self.inMemoryOptions)
    let id = UUID()

    #expect(throws: RoutineStoreError.notFound(id)) {
      try environment.routineStore.duplicate(id: id)
    }
  }
}
