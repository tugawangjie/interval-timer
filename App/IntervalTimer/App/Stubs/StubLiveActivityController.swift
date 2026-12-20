//
//  StubLiveActivityController.swift
//  IntervalTimer
//
//  Purpose: Placeholder Live Activity controller until ActivityKitController lands.
//  Owner: T02 Contracts (plan.md 4.9); replaced by T08
//  Depends on: LiveActivityControlling
//  Must not import: n/a
//

import IntervalCore

/// A ``LiveActivityControlling`` that does nothing. Placeholder until T08.
@MainActor
final class StubLiveActivityController: LiveActivityControlling {
  /// Does nothing.
  func start(name: String, state: WorkoutActivityState) {}
  /// Does nothing.
  func update(_ state: WorkoutActivityState) {}
  /// Does nothing.
  func end() {}
}
