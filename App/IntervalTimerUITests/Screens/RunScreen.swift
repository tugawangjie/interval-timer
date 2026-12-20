//
//  RunScreen.swift
//  IntervalTimerUITests
//
//  Purpose: Page object for the workout run screen.
//  Owner: T09 UI test infrastructure
//  Depends on: AccessibilityID
//  Must not import: n/a
//

import XCTest

/// Page object for the run screen, built only on ``AccessibilityID``.
@MainActor
struct RunScreen {
  let app: XCUIApplication

  /// The current interval label.
  var label: XCUIElement { find(.runLabel) }
  /// The remaining-time countdown.
  var countdown: XCUIElement { find(.runCountdown) }
  /// The "Next: ..." text.
  var next: XCUIElement { find(.runNext) }
  /// The Pause button.
  var pauseButton: XCUIElement { find(.runPause) }
  /// The Resume button.
  var resumeButton: XCUIElement { find(.runResume) }

  /// Whether the run screen appears within the timeout.
  func isShowing(timeout: TimeInterval = 5) -> Bool {
    countdown.waitForExistence(timeout: timeout)
  }

  /// Taps Pause.
  func tapPause() { pauseButton.tap() }

  /// Taps Resume.
  func tapResume() { resumeButton.tap() }

  /// Taps Stop and confirms.
  func stopAndConfirm() {
    find(.runStop).tap()
    find(.runStopConfirm).tap()
  }

  /// Taps Stop and keeps the workout running.
  func stopAndCancel() {
    find(.runStop).tap()
    find(.runStopCancel).tap()
  }

  private func find(_ id: AccessibilityID) -> XCUIElement {
    app.descendants(matching: .any).matching(identifier: id.identifier).firstMatch
  }
}
