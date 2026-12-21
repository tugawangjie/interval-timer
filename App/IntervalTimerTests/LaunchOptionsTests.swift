//
//  LaunchOptionsTests.swift
//  IntervalTimerTests
//
//  Purpose: Checks launch argument parsing and the test hooks built from it.
//  Owner: T09 UI test infrastructure (plan.md 4.9)
//  Depends on: LaunchOptions, AppEnvironment, RecordingCuePlayer, FixtureRoutines
//  Must not import: n/a
//

import Foundation
import IntervalCore
import Testing

@testable import IntervalTimer

@MainActor
struct LaunchOptionsTests {
  @Test("No arguments leaves every hook off")
  func emptyArgumentsAreDefaults() {
    #expect(LaunchOptions(arguments: []) == LaunchOptions())
  }

  @Test("Every documented argument is parsed")
  func parsesAllArguments() {
    let options = LaunchOptions(
      arguments: [
        "/path/App", "-uiTesting", "-storeURL", "/tmp/x.store", "-resetStore", "-skipSample",
        "-fixture", "short", "-cueLog", "-fakeLiveActivity",
      ])

    #expect(
      options
        == LaunchOptions(
          isUITesting: true, storeURL: URL(fileURLWithPath: "/tmp/x.store"), resetStore: true,
          skipSample: true, fixture: "short", cueLog: true, fakeLiveActivity: true))
  }

  @Test("Unknown arguments are ignored")
  func ignoresUnknownArguments() {
    let options = LaunchOptions(arguments: ["-bogus", "-uiTesting", "-AppleLanguages", "(en)"])

    #expect(options == LaunchOptions(isUITesting: true))
  }

  @Test("A value flag at the end of the list is treated as absent")
  func missingTrailingValueIsAbsent() {
    let options = LaunchOptions(arguments: ["-uiTesting", "-fixture"])

    #expect(options.fixture == nil)
    #expect(options.isUITesting)
  }

  @Test("A value flag followed by another flag is treated as absent")
  func valueFlagFollowedByFlagIsAbsent() {
    let options = LaunchOptions(arguments: ["-storeURL", "-resetStore"])

    #expect(options.storeURL == nil)
    #expect(options.resetStore)
  }

  @Test("The cueLog flag swaps in a recording cue player that logs in order")
  func cueLogRecordsCues() throws {
    let environment = AppEnvironment.make(launchOptions: LaunchOptions(cueLog: true))

    environment.cuePlayer.play(.sound(.bell), label: "A")
    environment.cuePlayer.play(.speak, label: "B")
    environment.cuePlayer.playFinish()

    #expect(environment.testHooks.cuePlayer?.log == "sound:bell:A,speak:B,finish")
  }

  @Test("Without the cueLog flag no recorder exists")
  func noRecorderByDefault() {
    let environment = AppEnvironment.make(launchOptions: LaunchOptions())

    #expect(environment.testHooks.cuePlayer == nil)
    #expect(environment.testHooks.liveActivity == nil)
  }

  @Test("The short fixture totals 8 seconds and the sample fixture 660 seconds")
  func fixtureShapes() throws {
    let short = try #require(FixtureRoutines.routine(named: "short"))
    let sample = try #require(FixtureRoutines.routine(named: "sample"))

    #expect(short.warmup?.duration == 1)
    #expect(short.cycles[0].intervals.map(\.duration) == [2, 1])
    #expect(short.cycles[0].repeatCount == 2)
    #expect(short.cooldown?.duration == 1)
    #expect(sample.name == "Jump Rope HIIT")
    #expect(sample.cycles[0].repeatCount == 8)
    #expect(FixtureRoutines.routine(named: "nope") == nil)
  }

  @Test("The twocycle fixture runs A1 A2 A1 A2 B1 for 21 seconds")
  func twoCycleFixtureShape() throws {
    let twoCycle = try #require(FixtureRoutines.routine(named: "twocycle"))

    #expect(twoCycle.cycles.map(\.repeatCount) == [2, 1])
    #expect(twoCycle.cycles.map { $0.intervals.map(\.label) } == [["A1", "A2"], ["B1"]])
    #expect(twoCycle.totalDuration == 21)
  }
}
