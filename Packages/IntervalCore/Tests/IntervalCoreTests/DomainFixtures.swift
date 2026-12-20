//
//  DomainFixtures.swift
//  IntervalCoreTests
//
//  Purpose: Builds routines shared by the domain and schedule tests.
//  Owner: T03 Domain model
//  Depends on: RoutineSpec, IntervalSpec
//  Must not import: n/a
//

@testable import IntervalCore

func makeInterval(_ label: String = "A", duration: Int = 10, cue: Cue = .speak) -> IntervalSpec {
  IntervalSpec(label: label, duration: duration, cue: cue)
}

/// The spec's sample routine: warmup 2:00, 8 x [Fast skip 0:40, Rest 0:20], cooldown 1:00.
func makeSampleRoutine() -> RoutineSpec {
  RoutineSpec(
    name: "Jump Rope HIIT",
    warmup: makeInterval("Warmup", duration: 120),
    cycle: [
      makeInterval("Fast skip", duration: 40, cue: .sound(.boxingBell)),
      makeInterval("Rest", duration: 20, cue: .sound(.chime)),
    ],
    cycleCount: 8,
    cooldown: makeInterval("Cooldown", duration: 60))
}

func makeValidRoutine() -> RoutineSpec {
  RoutineSpec(name: "Routine", cycle: [makeInterval()], cycleCount: 1)
}
