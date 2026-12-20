//
//  IntervalTimerWidgets.swift
//  IntervalTimerWidgets
//
//  Purpose: Widget extension entry point that registers the workout Live Activity.
//  Owner: T08 Live Activity (plan.md 3)
//  Depends on: WorkoutLiveActivity
//  Must not import: n/a
//

import SwiftUI
import WidgetKit

@main
struct IntervalTimerWidgetsBundle: WidgetBundle {
  var body: some Widget {
    WorkoutLiveActivity()
  }
}
