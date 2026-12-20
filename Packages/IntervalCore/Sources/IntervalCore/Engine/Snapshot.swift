//
//  Snapshot.swift
//  IntervalCore
//
//  Purpose: Immutable view of a workout at one instant, consumed by the run screen.
//  Owner: T02 Contracts (plan.md 4.4)
//  Depends on: Step
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation

/// What the run screen and Live Activity need to know right now.
///
/// Spec: Running a workout. `idle` and `finished` snapshots carry no step.
public struct Snapshot: Equatable, Sendable {
  /// Where the session is in its lifecycle.
  public enum Phase: Equatable, Sendable {
    /// Created but not started. Not in the plan's list; added so "before start" is representable.
    case idle
    /// Counting down, including the get-ready step.
    case running
    /// Frozen by the user or by an audio interruption.
    case paused
    /// Completed naturally or stopped. Terminal.
    case finished
  }

  /// Lifecycle phase.
  public let phase: Phase
  /// The current step, or `nil` while `idle` and after `finished`.
  public let step: Step?
  /// Exact seconds left in the current step. Frozen while paused; `0` when there is no step.
  public let remaining: TimeInterval
  /// Label for "Next: ...", or ``Schedule/finishLabel`` on the last step. `nil` without a step.
  public let nextLabel: String?
  /// Seconds of workout time that count toward "total workout time" on the Done screen.
  ///
  /// Excludes the get-ready step and all paused time. Frozen while paused.
  public let activeElapsed: TimeInterval

  /// Whole seconds to display: `remaining` rounded up, so `0:01` shows until the step truly
  /// ends and `0:00` never appears mid-interval.
  public var displayedRemainingSeconds: Int {
    Int(remaining.rounded(.up))
  }

  /// Creates a snapshot.
  public init(
    phase: Phase, step: Step?, remaining: TimeInterval, nextLabel: String?,
    activeElapsed: TimeInterval
  ) {
    self.phase = phase
    self.step = step
    self.remaining = remaining
    self.nextLabel = nextLabel
    self.activeElapsed = activeElapsed
  }
}
