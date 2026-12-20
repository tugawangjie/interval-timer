//
//  ContractsTests.swift
//  IntervalCoreTests
//
//  Purpose: Checks the shared contracts that are plain data: clock, Live Activity state, limits, and sounds.
//  Owner: T02 Contracts
//  Depends on: ManualClock, WorkoutActivityState, Limits, SoundID
//  Must not import: n/a
//

import Foundation
import Testing

@testable import IntervalCore

@Test("ManualClock moves only when advanced")
func manualClockAdvancesOnlyOnRequest() {
  let clock = ManualClock()
  let start = clock.now()

  #expect(clock.now() == start)
  clock.advance(by: 2.5)

  #expect(clock.now() == start.addingTimeInterval(2.5))
}

@Test("Live Activity state survives an encode and decode round trip")
func activityStateRoundTrips() throws {
  let running = WorkoutActivityState(
    label: "Fast skip", nextLabel: "Rest", stepEnd: Date(timeIntervalSince1970: 1_000),
    pausedRemaining: nil)
  let paused = WorkoutActivityState(
    label: "Rest", nextLabel: "Finish", stepEnd: nil, pausedRemaining: 12)

  for state in [running, paused] {
    let data = try JSONEncoder().encode(state)
    #expect(try JSONDecoder().decode(WorkoutActivityState.self, from: data) == state)
  }
}

@Test("Limits match the spec")
func limitsMatchSpec() {
  #expect(Limits.duration == 1...3599)
  #expect(Limits.cycleCount == 1...99)
  #expect(Limits.intervalsPerCycle == 1...20)
  #expect(Limits.labelLength == 1...30)
}

@Test("Sound ids are the eight spec sounds")
func soundCatalogHasEightSounds() {
  #expect(SoundID.allCases.count == 8)
}

@Test("Displayed remaining time rounds up")
func displayedRemainingRoundsUp() {
  func shown(_ remaining: TimeInterval) -> Int {
    Snapshot(phase: .running, step: nil, remaining: remaining, nextLabel: nil, activeElapsed: 0)
      .displayedRemainingSeconds
  }

  #expect(shown(2.01) == 3)
  #expect(shown(2.0) == 2)
  #expect(shown(0.01) == 1)
}
