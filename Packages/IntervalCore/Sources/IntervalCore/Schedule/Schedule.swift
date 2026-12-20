//
//  Schedule.swift
//  IntervalCore
//
//  Purpose: Flattens a routine into ordered, timed steps.
//  Owner: T02 Contracts (plan.md 4.3); logic lands in T03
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
  /// Label returned by ``nextLabel(after:)`` when no step follows.
  public static let finishLabel = "Finish"

  /// All steps in run order. Empty only for the stub; a real schedule always has at least the
  /// get-ready step and one interval.
  public let steps: [Step]

  /// Builds a schedule from hand-made steps, for tests and previews.
  public init(steps: [Step]) {
    self.steps = steps
  }

  /// Builds the schedule for a valid routine.
  ///
  /// Final behavior: step 0 is get-ready with no cue, then warmup if present, then
  /// `cycleCount` copies of the cycle in order, then cooldown if present. `start` offsets are
  /// cumulative from the beginning of get-ready. An invalid routine has unspecified output;
  /// callers validate first.
  /// - Note: This is a stub that produces no steps until task T03.
  public init(routine: RoutineSpec) {
    // TODO(T03): build steps per plan.md 4.3.
    self.steps = []
  }

  /// Returns the label of the step after `step`, or ``finishLabel`` when `step` is the last one.
  ///
  /// This is what the run screen shows as "Next: ...". It also returns ``finishLabel`` for a
  /// step that is not in the schedule.
  /// - Note: The stub always returns ``finishLabel`` until task T03.
  public func nextLabel(after step: Step) -> String {
    // TODO(T03): look up the following step.
    Schedule.finishLabel
  }
}
