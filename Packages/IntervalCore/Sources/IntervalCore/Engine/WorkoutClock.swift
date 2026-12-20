//
//  WorkoutClock.swift
//  IntervalCore
//
//  Purpose: Abstracts wall-clock time so the engine is testable.
//  Owner: T02 Contracts (plan.md 4.4)
//  Depends on: none
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation

/// A source of the current wall-clock time.
///
/// Spec: Audio and background behavior. Timing comes from timestamps, not tick counting, so
/// backgrounding and pausing cannot desync a workout.
public protocol WorkoutClock: Sendable {
  /// Returns the current date. Must be monotonic enough that two calls never go backwards
  /// during a workout.
  func now() -> Date
}
