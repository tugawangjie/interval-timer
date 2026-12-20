//
//  Step.swift
//  IntervalCore
//
//  Purpose: One entry in the flattened workout schedule.
//  Owner: T02 Contracts (plan.md 4.3)
//  Depends on: Cue
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation

/// A single timed entry in a ``Schedule``.
///
/// "Step" is the schedule's output term; the spec calls the inputs intervals.
public struct Step: Equatable, Sendable {
  /// What the step is, and where it sits in the routine.
  public enum Kind: Equatable, Sendable {
    /// The silent 3-second countdown before the first interval.
    case getReady
    /// The warmup interval.
    case warmup
    /// A cycle interval. Both `round` and `position` are zero-based.
    case cycle(round: Int, position: Int)
    /// The cooldown interval.
    case cooldown
  }

  /// Zero-based position in the schedule. The get-ready step is always index 0.
  public let index: Int
  /// What the step is.
  public let kind: Kind
  /// Text shown on screen. The get-ready step uses "Get ready".
  public let label: String
  /// What fires when the step starts. `nil` for get-ready, which is silent.
  public let cue: Cue?
  /// Seconds from the start of the get-ready step to the start of this step.
  public let start: TimeInterval
  /// Length of the step in seconds.
  public let duration: TimeInterval

  /// Creates a step.
  public init(
    index: Int, kind: Kind, label: String, cue: Cue?, start: TimeInterval, duration: TimeInterval
  ) {
    self.index = index
    self.kind = kind
    self.label = label
    self.cue = cue
    self.start = start
    self.duration = duration
  }
}
