//
//  WorkoutActivityState+Snapshot.swift
//  IntervalTimer
//
//  Purpose: Maps a workout snapshot to the content shown by the Live Activity.
//  Owner: T08 Live Activity
//  Depends on: Snapshot, Schedule, WorkoutActivityState
//  Must not import: SwiftUI, ActivityKit
//

import Foundation
import IntervalCore

extension WorkoutActivityState {
  /// Builds the Live Activity content for a snapshot.
  ///
  /// A running snapshot sets ``stepEnd`` to `now + remaining` so the system timer counts down
  /// without waking the app. A paused snapshot freezes the displayed seconds in
  /// ``pausedRemaining`` instead. The next label falls back to the schedule when the snapshot
  /// has none.
  /// - Parameters:
  ///   - snapshot: The current workout state.
  ///   - schedule: The schedule being run, used to look up the next label.
  ///   - now: The wall-clock time the snapshot was taken.
  /// - Returns: The content, or `nil` for idle and finished snapshots, which have no step.
  static func make(from snapshot: Snapshot, schedule: Schedule, now: Date) -> WorkoutActivityState?
  {
    guard let step = snapshot.step else { return nil }
    let nextLabel = snapshot.nextLabel ?? schedule.nextLabel(after: step)

    switch snapshot.phase {
    case .running:
      return WorkoutActivityState(
        label: step.label, nextLabel: nextLabel,
        stepEnd: now.addingTimeInterval(snapshot.remaining), pausedRemaining: nil)
    case .paused:
      return WorkoutActivityState(
        label: step.label, nextLabel: nextLabel,
        stepEnd: nil, pausedRemaining: snapshot.displayedRemainingSeconds)
    case .idle, .finished:
      return nil
    }
  }
}
