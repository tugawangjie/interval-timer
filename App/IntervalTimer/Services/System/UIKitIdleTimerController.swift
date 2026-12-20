//
//  UIKitIdleTimerController.swift
//  IntervalTimer
//
//  Purpose: Real idle timer control backed by UIApplication.
//  Owner: T12 Run feature
//  Depends on: IdleTimerControlling
//  Must not import: SwiftUI
//

import UIKit

/// An ``IdleTimerControlling`` that toggles `UIApplication.isIdleTimerDisabled`.
@MainActor
final class UIKitIdleTimerController: IdleTimerControlling {
  /// Creates a controller for the shared application.
  init() {}

  /// Sets `isIdleTimerDisabled`; setting the current value again is harmless.
  func setIdleTimerDisabled(_ disabled: Bool) {
    UIApplication.shared.isIdleTimerDisabled = disabled
  }
}
