//
//  RoutineSpec+TotalDuration.swift
//  IntervalCore
//
//  Purpose: Adds the total running time to a routine.
//  Owner: T03 Domain model
//  Depends on: RoutineSpec, CycleSpec
//  Must not import: UIKit, SwiftUI, AVFoundation
//

extension RoutineSpec {
  /// The total running time of the routine, excluding the get-ready countdown.
  ///
  /// Sums the warmup, every cycle's ``CycleSpec/duration`` (its intervals times its repeat
  /// count), and the cooldown. A repeat count below 1 counts as zero rounds so drafts never
  /// produce a negative total.
  /// - Returns: Whole seconds.
  public var totalDuration: Int {
    (warmup?.duration ?? 0) + cycles.reduce(0) { $0 + $1.duration } + (cooldown?.duration ?? 0)
  }
}
