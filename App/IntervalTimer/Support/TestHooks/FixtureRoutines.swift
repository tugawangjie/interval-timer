//
//  FixtureRoutines.swift
//  IntervalTimer
//
//  Purpose: Named routines that `-fixture <name>` seeds for deterministic tests.
//  Owner: T09 UI test infrastructure (plan.md 4.9)
//  Depends on: RoutineSpec
//  Must not import: SwiftUI
//

import IntervalCore

/// Routines available through the `-fixture` launch argument.
public enum FixtureRoutines {
  /// Returns the routine for a fixture name, or `nil` when the name is unknown.
  ///
  /// - `short`: warmup 1s, 2 x [A 2s, B 1s], cooldown 1s (finishes in 8 seconds).
  /// - `twocycle`: "Two cycles", 2 x [A1 5s, A2 5s] then 1 x [B1 1s], no warmup or cooldown
  ///   (finishes in 21 seconds). The first cycle is named "Cycle A", the second is unnamed.
  /// - `sample`: "Jump Rope HIIT", warmup 2:00, 8 x [Fast skip 0:40, Rest 0:20], cooldown 1:00.
  public static func routine(named name: String) -> RoutineSpec? {
    switch name {
    case "short":
      return RoutineSpec(
        name: "Short",
        warmup: IntervalSpec(label: "Warmup", duration: 1, cue: .sound(.bell)),
        cycle: [
          IntervalSpec(label: "A", duration: 2, cue: .sound(.bell)),
          IntervalSpec(label: "B", duration: 1, cue: .speak),
        ],
        cycleCount: 2,
        cooldown: IntervalSpec(label: "Cooldown", duration: 1, cue: .sound(.chime)))
    case "twocycle":
      return RoutineSpec(
        name: "Two cycles",
        cycles: [
          CycleSpec(
            name: "Cycle A",
            intervals: [
              IntervalSpec(label: "A1", duration: 5, cue: .sound(.bell)),
              IntervalSpec(label: "A2", duration: 5, cue: .speak),
            ], repeatCount: 2),
          CycleSpec(
            intervals: [IntervalSpec(label: "B1", duration: 1, cue: .sound(.chime))],
            repeatCount: 1),
        ])
    case "sample":
      return RoutineSpec(
        name: "Jump Rope HIIT",
        warmup: IntervalSpec(label: "Warmup", duration: 120, cue: .sound(.bell)),
        cycle: [
          IntervalSpec(label: "Fast skip", duration: 40, cue: .sound(.whistle)),
          IntervalSpec(label: "Rest", duration: 20, cue: .sound(.chime)),
        ],
        cycleCount: 8,
        cooldown: IntervalSpec(label: "Cooldown", duration: 60, cue: .sound(.bell)))
    default:
      return nil
    }
  }
}
