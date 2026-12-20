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
  /// Contract for the final implementation (Spec: Domain model, AC 2):
  /// - Labels and the routine name are trimmed of surrounding whitespace first, so an
  ///   all-whitespace text is ``ValidationIssue/Reason/empty``.
  /// - Durations are checked against ``Limits/duration``, the cycle count against
  ///   ``Limits/cycleCount``, and the interval count against ``Limits/intervalsPerCycle``.
  /// - Warmup and cooldown are validated only when present.
  /// - All problems are reported at once, never just the first, in editor order: name, warmup,
  ///   cycle intervals by index, ``ValidationIssue/Field/cycleIntervals``, cycle count, cooldown.
  /// - Cues are always valid.
  public static func issues(for routine: RoutineSpec) -> [ValidationIssue] {
    var issues: [ValidationIssue] = []

    if let reason = labelReason(routine.name) {
      issues.append(ValidationIssue(field: .name, reason: reason))
    }
    if let warmup = routine.warmup {
      issues += intervalIssues(warmup, slot: .warmup)
    }
    for (index, interval) in routine.cycle.enumerated() {
      issues += intervalIssues(interval, slot: .cycle(index: index))
    }
    if let reason = rangeReason(routine.cycle.count, in: Limits.intervalsPerCycle) {
      issues.append(ValidationIssue(field: .cycleIntervals, reason: reason))
    }
    if let reason = rangeReason(routine.cycleCount, in: Limits.cycleCount) {
      issues.append(ValidationIssue(field: .cycleCount, reason: reason))
    }
    if let cooldown = routine.cooldown {
      issues += intervalIssues(cooldown, slot: .cooldown)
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
