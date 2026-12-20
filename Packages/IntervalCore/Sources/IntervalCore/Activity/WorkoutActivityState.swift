//
//  WorkoutActivityState.swift
//  IntervalCore
//
//  Purpose: Codable data shown by the Live Activity, usable on macOS for tests.
//  Owner: T02 Contracts (plan.md 4.7)
//  Depends on: none
//  Must not import: UIKit, SwiftUI, ActivityKit
//

import Foundation

/// The dynamic content of the workout Live Activity.
///
/// Exactly one of ``stepEnd`` and ``pausedRemaining`` is non-`nil`.
/// Spec: Lock screen / Live Activity.
public struct WorkoutActivityState: Codable, Hashable, Sendable {
  /// Label of the current interval.
  public let label: String
  /// Label of the next interval, or "Finish" during the last one.
  public let nextLabel: String
  /// Absolute end of the current step while running. Drives the system timer so the countdown
  /// renders without waking the app. `nil` while paused.
  public let stepEnd: Date?
  /// Frozen whole seconds left while paused. `nil` while running.
  public let pausedRemaining: Int?

  /// Creates a state value.
  public init(label: String, nextLabel: String, stepEnd: Date?, pausedRemaining: Int?) {
    self.label = label
    self.nextLabel = nextLabel
    self.stepEnd = stepEnd
    self.pausedRemaining = pausedRemaining
  }
}
