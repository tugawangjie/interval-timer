//
//  EngineTestSupport.swift
//  IntervalCoreTests
//
//  Purpose: Hand-built schedules and helpers shared by the engine tests.
//  Owner: T04 Workout engine
//  Depends on: Schedule, Step, ManualClock, WorkoutSession
//  Must not import: n/a
//

import Foundation

@testable import IntervalCore

enum EngineFixtures {
  /// Builds a schedule from `(label, duration)` pairs behind a 3-second get-ready step.
  static func schedule(_ intervals: [(String, TimeInterval)]) -> Schedule {
    var steps = [
      Step(index: 0, kind: .getReady, label: "Get ready", cue: nil, start: 0, duration: 3)
    ]
    var start: TimeInterval = 3
    for (offset, interval) in intervals.enumerated() {
      steps.append(
        Step(
          index: offset + 1, kind: .cycle(cycle: 0, round: 0, position: offset), label: interval.0,
          cue: .speak, start: start, duration: interval.1))
      start += interval.1
    }
    return Schedule(steps: steps)
  }

  /// Warmup 120, 8 x [40, 20], cooldown 60: 660 seconds plus get-ready.
  static func sampleSchedule() -> Schedule {
    var steps = [
      Step(index: 0, kind: .getReady, label: "Get ready", cue: nil, start: 0, duration: 3),
      Step(index: 1, kind: .warmup, label: "Warmup", cue: .speak, start: 3, duration: 120),
    ]
    var start: TimeInterval = 123
    for round in 0..<8 {
      for (position, entry) in [("Fast skip", 40.0), ("Rest", 20.0)].enumerated() {
        steps.append(
          Step(
            index: steps.count, kind: .cycle(cycle: 0, round: round, position: position),
            label: entry.0,
            cue: .speak, start: start, duration: entry.1))
        start += entry.1
      }
    }
    steps.append(
      Step(
        index: steps.count, kind: .cooldown, label: "Cooldown", cue: .speak, start: start,
        duration: 60))
    return Schedule(steps: steps)
  }

  /// Three steps after get-ready: A 5s, B 5s, C 5s. Total 18s.
  static func threeSteps() -> Schedule {
    schedule([("A", 5), ("B", 5), ("C", 5)])
  }
}
