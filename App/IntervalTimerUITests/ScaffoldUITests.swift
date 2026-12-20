// Purpose: smoke UI test proving the app launches under `make test-ui`.
// Implements: plan.md section 5.1 and 5.3 (UI test layer).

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
