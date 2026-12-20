//
//  WorkoutLiveActivity.swift
//  IntervalTimerWidgets
//
//  Purpose: Widget configuration for the workout Live Activity and Dynamic Island.
//  Owner: T08 Live Activity (plan.md 4.7)
//  Depends on: WorkoutActivityAttributes, LockScreenView, DynamicIsland views
//  Must not import: n/a
//

import ActivityKit
import IntervalCore
import SwiftUI
import WidgetKit

/// The Live Activity shown on the lock screen and in the Dynamic Island while a workout runs.
struct WorkoutLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
      LockScreenView(routineName: context.attributes.routineName, state: context.state)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          ExpandedLeadingView(state: context.state)
        }
        DynamicIslandExpandedRegion(.trailing) {
          ExpandedTrailingView(state: context.state)
        }
        DynamicIslandExpandedRegion(.bottom) {
          ExpandedBottomView(routineName: context.attributes.routineName, state: context.state)
        }
      } compactLeading: {
        CompactLeadingView(state: context.state)
      } compactTrailing: {
        CompactTrailingView(state: context.state)
      } minimal: {
        MinimalView(state: context.state)
      }
    }
  }
}
