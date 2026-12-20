//
//  LockScreenView.swift
//  IntervalTimerWidgets
//
//  Purpose: Lock screen and banner presentation of the workout Live Activity.
//  Owner: T08 Live Activity (plan.md 4.7)
//  Depends on: WorkoutActivityState, WorkoutCountdownText
//  Must not import: n/a
//

import ActivityKit
import IntervalCore
import SwiftUI
import WidgetKit

/// Lock screen presentation: routine name, current label, large countdown, and next label.
struct LockScreenView: View {
  let routineName: String
  let state: WorkoutActivityState

  private var isPaused: Bool { state.stepEnd == nil }

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack {
        Text(routineName)
          .font(.footnote)
          .foregroundStyle(.secondary)
          .lineLimit(1)
        Spacer()
        if isPaused {
          Text("Paused")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.orange)
        }
      }
      Text(state.label)
        .font(.title3.weight(.semibold))
        .lineLimit(1)
      WorkoutCountdownText(state: state)
        .font(.system(size: 48, weight: .bold, design: .rounded))
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(isPaused ? .secondary : .primary)
      Text("Next: \(state.nextLabel)")
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }
    .padding(16)
    .accessibilityElement(children: .combine)
  }
}

#Preview("Lock screen, running", as: .content, using: WorkoutPreviewData.attributes) {
  WorkoutLiveActivity()
} contentStates: {
  WorkoutPreviewData.running
}

#Preview("Lock screen, paused", as: .content, using: WorkoutPreviewData.attributes) {
  WorkoutLiveActivity()
} contentStates: {
  WorkoutPreviewData.paused
}
