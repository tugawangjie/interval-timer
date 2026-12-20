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

func makeCycle(
  _ name: String? = nil, durations: [Int] = [30, 30], repeatCount: Int = 5
) -> CycleSpec {
  CycleSpec(
    name: name,
    intervals: durations.enumerated().map { makeInterval("I\($0)", duration: $1) },
    repeatCount: repeatCount)
}

/// Warmup 60, Cycle A = 5 x [30, 30], Cycle B = 2 x [20, 10, 10], cooldown 30.
func makeTwoCycleRoutine(warmup: Bool = true, cooldown: Bool = true) -> RoutineSpec {
  RoutineSpec(
    name: "Two blocks",
    warmup: warmup ? makeInterval("Warmup", duration: 60) : nil,
    cycles: [
      CycleSpec(
        name: "A",
        intervals: [makeInterval("A1", duration: 30), makeInterval("A2", duration: 30)],
        repeatCount: 5),
      CycleSpec(
        name: "B",
        intervals: [
          makeInterval("B1", duration: 20), makeInterval("B2", duration: 10),
          makeInterval("B3", duration: 10),
        ], repeatCount: 2),
    ],
    cooldown: cooldown ? makeInterval("Cooldown", duration: 30) : nil)
}
