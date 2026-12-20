//
//  Limits.swift
//  IntervalCore
//
//  Purpose: Single home for every numeric and length limit.
//  Owner: T02 Contracts (plan.md 4.2)
//  Depends on: none
//  Must not import: UIKit, SwiftUI, AVFoundation
//

/// The product limits from the spec, defined once so UI and validation cannot drift apart.
///
/// Spec: Domain model (limits). All ranges are inclusive.
public enum Limits {
  /// Allowed interval length in seconds: 1 second to 59:59.
  public static let duration: ClosedRange<Int> = 1...3599
  /// Allowed number of repetitions of one cycle (``CycleSpec/repeatCount``).
  public static let cycleCount: ClosedRange<Int> = 1...99
  /// Same range as ``cycleCount``, under the name the multi-cycle editor uses.
  public static let repeatCount: ClosedRange<Int> = cycleCount
  /// Allowed number of cycles in one routine (owner-requested addition, ADR 0002).
  public static let cyclesPerRoutine: ClosedRange<Int> = 1...10
  /// Allowed number of intervals inside each cycle.
  public static let intervalsPerCycle: ClosedRange<Int> = 1...20
  /// Allowed length in characters, after trimming, for interval labels and routine names.
  public static let labelLength: ClosedRange<Int> = 1...30
}
