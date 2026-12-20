//
//  LaunchSmokeUITests.swift
//  IntervalTimerUITests
//
//  Purpose: Smoke test proving the launch hooks and base class work end to end.
//  Owner: T09 UI test infrastructure
//  Depends on: ITUITestCase, LibraryScreen
//  Must not import: n/a
//

import XCTest

final class LaunchSmokeUITests: ITUITestCase {
  @MainActor
  func test_launchWithResetAndSkipSample_showsLibraryEmptyState() {
    launch(ITLaunchOptions(resetStore: true, skipSample: true))

    XCTAssertTrue(LibraryScreen(app: app).isShowingEmptyState())
  }
}
