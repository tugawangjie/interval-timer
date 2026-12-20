//
//  TestHooks.swift
//  IntervalTimer
//
//  Purpose: Holds the recording fakes and hidden log views that launch arguments switch on.
//  Owner: T09 UI test infrastructure (plan.md 4.9)
//  Depends on: LaunchOptions, RecordingCuePlayer, RecordingLiveActivityController, AccessibilityID
//  Must not import: n/a
//

import SwiftUI
import UIKit

/// The test-only objects created for one launch.
@MainActor
public struct TestHooks {
  /// Present when `-cueLog` is set.
  public let cuePlayer: RecordingCuePlayer?
  /// Present when `-fakeLiveActivity` is set.
  public let liveActivity: RecordingLiveActivityController?

  /// Creates the recorders requested by the options.
  public init(options: LaunchOptions) {
    cuePlayer = options.cueLog ? RecordingCuePlayer() : nil
    liveActivity = options.fakeLiveActivity ? RecordingLiveActivityController() : nil
  }

  /// Turns off UIKit and SwiftUI animations so UI tests do not wait on transitions.
  public static func disableAnimations() {
    UIView.setAnimationsEnabled(false)
  }
}

/// Overlay of invisible one-point elements exposing the recorded logs to UI tests.
///
/// The log text is the accessibility label, so tests read `element.label`.
struct TestHooksOverlay: View {
  let hooks: TestHooks

  var body: some View {
    VStack(spacing: 0) {
      if let cuePlayer = hooks.cuePlayer {
        logElement(.cueLog, text: cuePlayer.log)
      }
      if let liveActivity = hooks.liveActivity {
        logElement(.liveActivityLog, text: liveActivity.log)
      }
    }
    .allowsHitTesting(false)
  }

  private func logElement(_ id: AccessibilityID, text: String) -> some View {
    Color.clear
      .frame(width: 1, height: 1)
      .accessibilityElement()
      .accessibilityLabel(text)
      .accessibilityIdentifier(id.identifier)
  }
}
