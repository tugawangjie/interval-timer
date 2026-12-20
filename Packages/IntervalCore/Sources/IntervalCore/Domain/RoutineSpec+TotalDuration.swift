//
//  RoutineSpec+TotalDuration.swift
//  IntervalCore
//
//  Purpose: Adds the total running time to a routine.
//  Owner: T03 Domain model
//  Depends on: RoutineSpec
//  Must not import: UIKit, SwiftUI, AVFoundation
//

extension RoutineSpec {
  /// The total running time of the routine, excluding the get-ready countdown.
  ///
  /// Sums the warmup, the cycle repeated ``cycleCount`` times, and the cooldown. A negative
  /// cycle count counts as zero rounds so drafts never produce a negative total.
  /// - Returns: Whole seconds.
  public var totalDuration: Int {
    let cycleSeconds = cycle.reduce(0) { $0 + $1.duration }
    return (warmup?.duration ?? 0) + cycleSeconds * max(cycleCount, 0) + (cooldown?.duration ?? 0)
  }
}
