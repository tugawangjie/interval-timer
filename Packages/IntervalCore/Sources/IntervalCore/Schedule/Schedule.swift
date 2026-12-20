//
//  Schedule.swift
//  IntervalCore
//
//  Purpose: Flattens a routine into ordered, timed steps.
//  Owner: T03 Schedule (contract from T02, plan.md 4.3)
//  Depends on: RoutineSpec, Step
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation

/// The ordered steps of one workout run.
///
/// Spec: Domain model (execution order) and Running a workout.
public struct Schedule: Equatable, Sendable {
  /// Length of the silent get-ready step in seconds. Excluded from routine totals.
  public static let getReadyDuration: TimeInterval = 3
  /// Label of the get-ready step.
  public static let getReadyLabel = "Get ready"
  /// Label returned by ``nextLabel(after:)`` when no step follows.
  public static let finishLabel = "Finish"

  /// All steps in run order. A schedule built from a valid routine always has at least the
  /// get-ready step and one interval.
  public let steps: [Step]

  /// Builds a schedule from hand-made steps, for tests and previews.
  public init(steps: [Step]) {
    self.steps = steps
  }

  /// Builds the schedule for a valid routine.
  ///
  /// Step 0 is get-ready with no cue, then warmup if present, then each cycle in order with
  /// its own repeat count (all rounds of one cycle before the next cycle starts), then cooldown
  /// if present. `start` offsets are
  /// cumulative from the beginning of get-ready. An invalid routine has unspecified output;
  /// callers validate first.
  public init(routine: RoutineSpec) {
    var steps: [Step] = []
    var start: TimeInterval = 0

    func append(kind: Step.Kind, label: String, cue: Cue?, duration: TimeInterval) {
      steps.append(
        Step(
          index: steps.count, kind: kind, label: label, cue: cue, start: start,
          duration: duration))
      start += duration
    }

    append(
      kind: .getReady, label: Schedule.getReadyLabel, cue: nil,
      duration: Schedule.getReadyDuration)
    if let warmup = routine.warmup {
      append(
        kind: .warmup, label: warmup.label, cue: warmup.cue, duration: TimeInterval(warmup.duration)
      )
    }
    for (cycleIndex, cycle) in routine.cycles.enumerated() {
      for round in 0..<max(cycle.repeatCount, 0) {
        for (position, interval) in cycle.intervals.enumerated() {
          append(
            kind: .cycle(cycle: cycleIndex, round: round, position: position),
            label: interval.label, cue: interval.cue, duration: TimeInterval(interval.duration))
        }
      }
    }
    if let cooldown = routine.cooldown {
      append(
        kind: .cooldown, label: cooldown.label, cue: cooldown.cue,
        duration: TimeInterval(cooldown.duration))
    }
    self.steps = steps
  }

  /// Returns the label of the step after `step`, or ``finishLabel`` when `step` is the last one.
  ///
  /// This is what the run screen shows as "Next: ...". It also returns ``finishLabel`` for a
  /// step that is not in the schedule.
  public func nextLabel(after step: Step) -> String {
    guard let position = steps.firstIndex(of: step), position + 1 < steps.count else {
      return Schedule.finishLabel
    }
    return steps[position + 1].label
  }
}
