//
//  IdleTimerControlling.swift
//  IntervalTimer
//
//  Purpose: Contract for keeping the screen awake during a run.
//  Owner: T02 Contracts (plan.md 4.1, 4.8)
//  Depends on: none
//  Must not import: SwiftUI
//

/// Controls whether the device may auto-lock.
///
/// Spec: Running a workout, the screen stays awake while the run screen is in the foreground.
@MainActor
public protocol IdleTimerControlling: AnyObject {
  /// Disables or re-enables auto-lock.
  ///
  /// Idempotent. Callers must re-enable when the run screen disappears. This has no effect on
  /// background audio, which keeps working when the user locks the phone manually.
  func setIdleTimerDisabled(_ disabled: Bool)
}
