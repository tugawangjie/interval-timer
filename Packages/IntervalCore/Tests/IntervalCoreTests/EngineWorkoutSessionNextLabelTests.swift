//
//  EngineWorkoutSessionNextLabelTests.swift
//  IntervalCoreTests
//
//  Purpose: Verifies the next label a running session reports across the real sample routine.
//  Owner: T13 Acceptance tests
//  Depends on: WorkoutSession, Schedule, ManualClock, makeSampleRoutine
//  Must not import: n/a
//

import Foundation
import Testing

@testable import IntervalCore

@MainActor
@Suite("WorkoutSession next label")
struct EngineWorkoutSessionNextLabelTests {
  @Test("AC 5: every step of the sample routine reports the literal next label")
  func sampleRoutineReportsExpectedNextLabels() {
    let schedule = Schedule(routine: makeSampleRoutine())
    let clock = ManualClock()
    let session = WorkoutSession(schedule: schedule, clock: clock)
    var expected: [(label: String, next: String)] = [
      ("Get ready", "Warmup"), ("Warmup", "Fast skip"),
    ]
    for round in 0..<8 {
      expected.append(("Fast skip", "Rest"))
      expected.append(("Rest", round == 7 ? "Cooldown" : "Fast skip"))
    }
    expected.append(("Cooldown", "Finish"))
    var observed: [(label: String, next: String)] = []
    var elapsed: TimeInterval = 0

    session.start()
    for step in schedule.steps {
      // Sample in the middle of each step so rounding at boundaries cannot matter.
      let target = step.start + step.duration / 2
      clock.advance(by: target - elapsed)
      elapsed = target
      let snapshot = session.snapshot()
      observed.append((snapshot.step?.label ?? "", snapshot.nextLabel ?? ""))
    }

    #expect(observed.count == expected.count)
    #expect(zip(observed, expected).allSatisfy { $0.0 == $0.1 })
  }
}
