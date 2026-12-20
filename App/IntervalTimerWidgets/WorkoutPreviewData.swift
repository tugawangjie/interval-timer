//
//  WorkoutPreviewData.swift
//  IntervalTimerWidgets
//
//  Purpose: Sample attributes and states for SwiftUI previews of the Live Activity.
//  Owner: T08 Live Activity
//  Depends on: WorkoutActivityAttributes
//  Must not import: n/a
//

import Foundation
import IntervalCore

/// Sample data used only by previews.
enum WorkoutPreviewData {
  static var attributes: WorkoutActivityAttributes {
    WorkoutActivityAttributes(routineName: "Jump Rope HIIT")
  }

  static let running = WorkoutActivityState(
    label: "Fast skip", nextLabel: "Rest",
    stepEnd: Date.now.addingTimeInterval(32), pausedRemaining: nil)

  static let paused = WorkoutActivityState(
    label: "Fast skip", nextLabel: "Rest", stepEnd: nil, pausedRemaining: 32)
}
