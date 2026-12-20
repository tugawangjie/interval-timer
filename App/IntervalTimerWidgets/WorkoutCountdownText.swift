//
//  WorkoutCountdownText.swift
//  IntervalTimerWidgets
//
//  Purpose: Countdown text that uses the system timer while running and frozen time when paused.
//  Owner: T08 Live Activity (plan.md 4.7)
//  Depends on: WorkoutActivityState
//  Must not import: n/a
//

import IntervalCore
import SwiftUI

/// The remaining time of the current step.
///
/// While running it uses `Text(timerInterval:)` so the system updates it without waking the app.
/// While paused it shows the frozen seconds as static text.
struct WorkoutCountdownText: View {
  let state: WorkoutActivityState

  var body: some View {
    if let stepEnd = state.stepEnd {
      Text(timerInterval: Date.now...max(Date.now, stepEnd), pauseTime: nil, countsDown: true)
        .monospacedDigit()
    } else {
      Text(WorkoutCountdownText.format(seconds: state.pausedRemaining ?? 0))
        .monospacedDigit()
    }
  }

  /// Formats whole seconds as `m:ss`.
  static func format(seconds: Int) -> String {
    let clamped = max(0, seconds)
    return String(format: "%d:%02d", clamped / 60, clamped % 60)
  }
}
