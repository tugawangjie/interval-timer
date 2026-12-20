//
//  LiveActivityControlling.swift
//  IntervalTimer
//
//  Purpose: Contract for the workout Live Activity so view models can use fakes.
//  Owner: T02 Contracts (plan.md 4.7)
//  Depends on: WorkoutActivityState
//  Must not import: SwiftUI
//

import IntervalCore

/// Starts, updates, and ends the workout Live Activity.
///
/// Spec: Lock screen / Live Activity. Every method is fire-and-forget and never throws: when
/// Live Activities are disabled or ActivityKit fails, the call does nothing and the workout
/// keeps working.
@MainActor
public protocol LiveActivityControlling: AnyObject {
  /// Starts an activity for a routine. If one is already running it is ended first.
  func start(name: String, state: WorkoutActivityState)

  /// Replaces the content of the running activity. Does nothing when none is running.
  ///
  /// The app calls this only on step change, pause, and resume; the countdown itself is
  /// rendered by the system from ``WorkoutActivityState/stepEnd``.
  func update(_ state: WorkoutActivityState)

  /// Ends the activity immediately (no lingering lock screen card). Does nothing when none is running.
  func end()
}
