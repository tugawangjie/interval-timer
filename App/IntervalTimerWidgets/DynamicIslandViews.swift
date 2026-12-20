//
//  DynamicIslandViews.swift
//  IntervalTimerWidgets
//
//  Purpose: Compact, minimal, and expanded Dynamic Island presentations of the Live Activity.
//  Owner: T08 Live Activity (plan.md 4.7)
//  Depends on: WorkoutActivityState, WorkoutCountdownText
//  Must not import: n/a
//

import IntervalCore
import SwiftUI
import WidgetKit

/// Compact leading: the current label.
struct CompactLeadingView: View {
  let state: WorkoutActivityState

  var body: some View {
    Text(state.label)
      .font(.caption.weight(.semibold))
      .lineLimit(1)
      .frame(maxWidth: 64, alignment: .leading)
  }
}

/// Compact trailing: the countdown, dimmed while paused.
struct CompactTrailingView: View {
  let state: WorkoutActivityState

  var body: some View {
    WorkoutCountdownText(state: state)
      .font(.caption.weight(.semibold))
      .foregroundStyle(state.stepEnd == nil ? .orange : .primary)
      .frame(width: 44, alignment: .trailing)
  }
}

/// Minimal: the countdown alone, or a pause glyph while paused.
struct MinimalView: View {
  let state: WorkoutActivityState

  var body: some View {
    if state.stepEnd == nil {
      Image(systemName: "pause.fill")
        .foregroundStyle(.orange)
    } else {
      WorkoutCountdownText(state: state)
        .font(.system(size: 11, weight: .semibold))
        .minimumScaleFactor(0.5)
    }
  }
}

/// Expanded leading: the current label.
struct ExpandedLeadingView: View {
  let state: WorkoutActivityState

  var body: some View {
    Text(state.label)
      .font(.title3.weight(.semibold))
      .lineLimit(1)
      .minimumScaleFactor(0.7)
  }
}

/// Expanded trailing: the large countdown.
struct ExpandedTrailingView: View {
  let state: WorkoutActivityState

  var body: some View {
    WorkoutCountdownText(state: state)
      .font(.system(size: 32, weight: .bold, design: .rounded))
      .foregroundStyle(state.stepEnd == nil ? .orange : .primary)
      .frame(maxWidth: 110, alignment: .trailing)
  }
}

/// Expanded bottom: routine name, paused marker, and next label.
struct ExpandedBottomView: View {
  let routineName: String
  let state: WorkoutActivityState

  var body: some View {
    HStack {
      Text(state.stepEnd == nil ? "Paused" : routineName)
        .foregroundStyle(state.stepEnd == nil ? .orange : .secondary)
        .lineLimit(1)
      Spacer()
      Text("Next: \(state.nextLabel)")
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }
    .font(.subheadline)
  }
}

#Preview(
  "Island compact, running", as: .dynamicIsland(.compact), using: WorkoutPreviewData.attributes
) {
  WorkoutLiveActivity()
} contentStates: {
  WorkoutPreviewData.running
}

#Preview(
  "Island compact, paused", as: .dynamicIsland(.compact), using: WorkoutPreviewData.attributes
) {
  WorkoutLiveActivity()
} contentStates: {
  WorkoutPreviewData.paused
}

#Preview(
  "Island minimal, running", as: .dynamicIsland(.minimal), using: WorkoutPreviewData.attributes
) {
  WorkoutLiveActivity()
} contentStates: {
  WorkoutPreviewData.running
}

#Preview(
  "Island minimal, paused", as: .dynamicIsland(.minimal), using: WorkoutPreviewData.attributes
) {
  WorkoutLiveActivity()
} contentStates: {
  WorkoutPreviewData.paused
}

#Preview(
  "Island expanded, running", as: .dynamicIsland(.expanded), using: WorkoutPreviewData.attributes
) {
  WorkoutLiveActivity()
} contentStates: {
  WorkoutPreviewData.running
}

#Preview(
  "Island expanded, paused", as: .dynamicIsland(.expanded), using: WorkoutPreviewData.attributes
) {
  WorkoutLiveActivity()
} contentStates: {
  WorkoutPreviewData.paused
}
