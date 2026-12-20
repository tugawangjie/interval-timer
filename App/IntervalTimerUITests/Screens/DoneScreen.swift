//
//  DoneScreen.swift
//  IntervalTimerUITests
//
//  Purpose: Page object for the workout completion screen.
//  Owner: T09 UI test infrastructure
//  Depends on: AccessibilityID
//  Must not import: n/a
//

import XCTest

/// Page object for the Done screen, built only on ``AccessibilityID``.
@MainActor
struct DoneScreen {
  let app: XCUIApplication

  /// The total workout time text.
  var total: XCUIElement { find(.doneTotal) }

  /// Whether the Done screen appears within the timeout.
  func isShowing(timeout: TimeInterval = 15) -> Bool {
    total.waitForExistence(timeout: timeout)
  }

  /// Taps "Back to Library".
  func tapBack() { find(.doneBack).tap() }

  private func find(_ id: AccessibilityID) -> XCUIElement {
    app.descendants(matching: .any).matching(identifier: id.identifier).firstMatch
  }
}
