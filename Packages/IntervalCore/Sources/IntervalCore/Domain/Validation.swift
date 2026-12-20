//
//  Validation.swift
//  IntervalCore
//
//  Purpose: Checks a routine draft against the product limits.
//  Owner: T02 Contracts (plan.md 4.2); logic lands in T03
//  Depends on: RoutineSpec, Limits, ValidationIssue
//  Must not import: UIKit, SwiftUI, AVFoundation
//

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
  ///
  /// - Note: This is a stub that always returns `[]` until task T03.
  public static func issues(for routine: RoutineSpec) -> [ValidationIssue] {
    // TODO(T03): implement per the contract above.
    []
  }
}
