//
//  RecordingLiveActivityController.swift
//  IntervalTimer
//
//  Purpose: Live Activity controller that records calls instead of using ActivityKit.
//  Owner: T09 UI test infrastructure (plan.md 4.9)
//  Depends on: LiveActivityControlling, WorkoutActivityState
//  Must not import: ActivityKit, SwiftUI
//

import IntervalCore
import Observation

/// A ``LiveActivityControlling`` that appends one entry per call to ``entries``.
///
/// Entry formats: `start:<name>:<label>`, `update:<label>:<paused|running>`, `end`.
@MainActor
@Observable
public final class RecordingLiveActivityController: LiveActivityControlling {
  /// Calls in order.
  public private(set) var entries: [String] = []

  /// Creates an empty recorder.
  public init() {}

  /// The entries joined with commas, as shown in the hidden `liveActivity.log` element.
  public var log: String { entries.joined(separator: ",") }

  /// Records the start.
  public func start(name: String, state: WorkoutActivityState) {
    entries.append("start:\(name):\(state.label)")
  }

  /// Records the update.
  public func update(_ state: WorkoutActivityState) {
    let phase = state.pausedRemaining == nil ? "running" : "paused"
    entries.append("update:\(state.label):\(phase)")
  }

  /// Records the end.
  public func end() {
    entries.append("end")
  }
}
