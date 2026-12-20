//
//  Validation.swift
//  IntervalCore
//
//  Purpose: Checks a routine draft against the product limits.
//  Owner: T03 Domain model (contract from T02, plan.md 4.2)
//  Depends on: RoutineSpec, Limits, ValidationIssue
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation

/// Validation of routine drafts.
public enum Validation {
  /// Returns every problem found in a routine, or an empty array when it is valid.
  ///
  /// Contract (Spec: Domain model, AC 2, ADR 0002):
  /// - Labels, cycle names, and the routine name are trimmed of surrounding whitespace first, so
  ///   an all-whitespace label is ``ValidationIssue/Reason/empty``. A blank cycle name is valid
  ///   (unnamed); only an over-long one is reported.
  /// - Durations are checked against ``Limits/duration``, each repeat count against
  ///   ``Limits/repeatCount``, each cycle's interval count against ``Limits/intervalsPerCycle``,
  ///   and the number of cycles against ``Limits/cyclesPerRoutine``.
  /// - Warmup and cooldown are validated only when present.
  /// - All problems are reported at once, never just the first, in editor order: name, warmup,
  ///   ``ValidationIssue/Field/cycles``, then for each cycle in order its name, its intervals by
  ///   index, ``ValidationIssue/Field/cycleIntervals(cycle:)``, and
  ///   ``ValidationIssue/Field/cycleCount(cycle:)``, then cooldown.
  /// - Cues are always valid.
  public static func issues(for routine: RoutineSpec) -> [ValidationIssue] {
    var issues: [ValidationIssue] = []

    if let reason = labelReason(routine.name) {
      issues.append(ValidationIssue(field: .name, reason: reason))
    }
    if let warmup = routine.warmup {
      issues += intervalIssues(warmup, slot: .warmup)
    }
    if let reason = rangeReason(routine.cycles.count, in: Limits.cyclesPerRoutine) {
      issues.append(ValidationIssue(field: .cycles, reason: reason))
    }
    for (cycleIndex, cycle) in routine.cycles.enumerated() {
      issues += cycleIssues(cycle, at: cycleIndex)
    }
    if let cooldown = routine.cooldown {
      issues += intervalIssues(cooldown, slot: .cooldown)
    }
    return issues
  }

  private static func cycleIssues(_ cycle: CycleSpec, at position: Int) -> [ValidationIssue] {
    var issues: [ValidationIssue] = []
    if let name = cycle.name,
      name.trimmingCharacters(in: .whitespacesAndNewlines).count > Limits.labelLength.upperBound
    {
      issues.append(ValidationIssue(field: .cycleName(cycle: position), reason: .tooLong))
    }
    for (index, interval) in cycle.intervals.enumerated() {
      issues += intervalIssues(interval, slot: .cycle(cycle: position, index: index))
    }
    if let reason = rangeReason(cycle.intervals.count, in: Limits.intervalsPerCycle) {
      issues.append(ValidationIssue(field: .cycleIntervals(cycle: position), reason: reason))
    }
    if let reason = rangeReason(cycle.repeatCount, in: Limits.repeatCount) {
      issues.append(ValidationIssue(field: .cycleCount(cycle: position), reason: reason))
    }
    return issues
  }

  private static func intervalIssues(
    _ interval: IntervalSpec, slot: ValidationIssue.Slot
  ) -> [ValidationIssue] {
    var issues: [ValidationIssue] = []
    if let reason = labelReason(interval.label) {
      issues.append(ValidationIssue(field: .interval(slot, .label), reason: reason))
    }
    if let reason = rangeReason(interval.duration, in: Limits.duration) {
      issues.append(ValidationIssue(field: .interval(slot, .duration), reason: reason))
    }
    return issues
  }

  private static func labelReason(_ text: String) -> ValidationIssue.Reason? {
    let length = text.trimmingCharacters(in: .whitespacesAndNewlines).count
    if length < Limits.labelLength.lowerBound { return .empty }
    if length > Limits.labelLength.upperBound { return .tooLong }
    return nil
  }

  private static func rangeReason(
    _ value: Int, in range: ClosedRange<Int>
  ) -> ValidationIssue.Reason? {
    if value < range.lowerBound { return .belowMinimum }
    if value > range.upperBound { return .aboveMaximum }
    return nil
  }
}
