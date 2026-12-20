//
//  RunDoneView.swift
//  IntervalTimer
//
//  Purpose: Completion screen showing total workout time and a way back to the library.
//  Owner: T12 Run feature
//  Depends on: RunStrings, AccessibilityID
//  Must not import: n/a
//

import SwiftUI

/// The screen shown after a routine completes. Spec: Running a workout, on completion.
struct RunDoneView: View {
  /// Total active workout time as `m:ss`, excluding get-ready and pauses.
  let totalText: String
  /// Called when the user taps "Back to Library".
  let onBack: () -> Void

  @ScaledMetric(relativeTo: .largeTitle) private var totalSize: CGFloat = 84

  var body: some View {
    VStack(spacing: 0) {
      Spacer(minLength: 16)
      VStack(spacing: 12) {
        Image(systemName: "checkmark.circle.fill")
          .font(.system(size: 56))
          .foregroundStyle(.tint)
          .accessibilityHidden(true)
        Text(RunStrings.doneTitle)
          .font(.largeTitle.weight(.semibold))
          .multilineTextAlignment(.center)
        Text(totalText)
          .font(.system(size: totalSize, weight: .bold, design: .rounded))
          .monospacedDigit()
          .lineLimit(1)
          .minimumScaleFactor(0.3)
          .accessibilityIdentifier(AccessibilityID.doneTotal.identifier)
        Text(RunStrings.doneCaption)
          .font(.title3)
          .foregroundStyle(Color.primary.opacity(0.72))
      }
      .padding(.horizontal, 24)
      Spacer(minLength: 16)
      Button(action: onBack) {
        Text(RunStrings.backToLibrary).frame(maxWidth: .infinity)
      }
      .buttonStyle(.borderedProminent)
      .controlSize(.large)
      .font(.title3.weight(.semibold))
      .padding(.horizontal, 24)
      .padding(.bottom, 24)
      .accessibilityIdentifier(AccessibilityID.doneBack.identifier)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }
}
