//
//  ScaffoldUITests.swift
//  IntervalTimerUITests
//
//  Purpose: Proves the app launches in the UI test layer.
//  Owner: T01 Scaffold (plan.md 3)
//  Depends on: PlaceholderScreen
//  Must not import: n/a
//

import XCTest

final class ScaffoldUITests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  @MainActor
  func testAppLaunchesAndShowsPlaceholder() {
    let app = XCUIApplication()
    app.launch()
    XCTAssertTrue(app.staticTexts["placeholder.title"].waitForExistence(timeout: 5))
  }
}
