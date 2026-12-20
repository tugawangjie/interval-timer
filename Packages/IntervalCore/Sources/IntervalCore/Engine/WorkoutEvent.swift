//
//  WorkoutEvent.swift
//  IntervalCore
//
//  Purpose: Events the engine reports to its driver.
//  Owner: T02 Contracts (plan.md 4.4)
//  Depends on: Step
//  Must not import: UIKit, SwiftUI, AVFoundation
//

/// Something that happened since the last ``WorkoutSession/poll()``.
public enum WorkoutEvent: Equatable, Sendable {
  /// A step began. The driver fires that step's cue. The get-ready step is reported too, with
  /// a `nil` cue.
  case stepStarted(Step)
  /// The last step ended naturally. Reported once. Never reported after a stop.
  case finished
}
