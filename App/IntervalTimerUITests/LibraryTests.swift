//
//  LibraryTests.swift
//  IntervalTimerUITests
//
//  Purpose: End-to-end tests of the routine library.
//  Owner: T10 Library feature
//  Depends on: ITUITestCase, LibraryScreen
//  Must not import: n/a
//

import XCTest

final class LibraryTests: ITUITestCase {
  @MainActor
  func testFirstLaunchShowsSampleRoutine() {
    launch(ITLaunchOptions(skipSample: false))
    let library = LibraryScreen(app: app)

    XCTAssertTrue(library.rowName(0).waitForExistence(timeout: 5))
    XCTAssertEqual(library.rowName(0).label, "Jump Rope HIIT")
    XCTAssertEqual(library.rowTotal(0).label, "Total 11:00")
  }

  @MainActor
  func testEmptyStateWhenNoRoutines() {
    launch()
    let library = LibraryScreen(app: app)

    XCTAssertTrue(library.isShowingEmptyState())
    library.emptyCreateButton.tap()

    XCTAssertTrue(element(.editorCancel).waitForExistence(timeout: 5))
  }

  @MainActor
  func testDuplicateRoutine() {
    launch(ITLaunchOptions(skipSample: false))
    let library = LibraryScreen(app: app)
    XCTAssertTrue(library.row(0).waitForExistence(timeout: 5))

    library.revealSwipeActions(ofRow: 0)
    element(.libraryDuplicate).tap()

    XCTAssertTrue(library.rowName(0).waitForExistence(timeout: 5))
    XCTAssertEqual(library.rowName(0).label, "Jump Rope HIIT copy")
    XCTAssertEqual(library.rowName(1).label, "Jump Rope HIIT")
  }

  @MainActor
  func testDeleteRequiresConfirmation() {
    launch(ITLaunchOptions(skipSample: false))
    let library = LibraryScreen(app: app)
    XCTAssertTrue(library.row(0).waitForExistence(timeout: 5))

    library.revealSwipeActions(ofRow: 0)
    element(.libraryDelete).tap()
    element(.libraryDeleteCancel).tap()
    XCTAssertTrue(library.row(0).exists)

    library.revealSwipeActions(ofRow: 0)
    element(.libraryDelete).tap()
    element(.libraryDeleteConfirm).tap()
    XCTAssertTrue(library.isShowingEmptyState())
  }

  @MainActor
  func testDeletedSampleStaysDeletedAfterRelaunch() {
    launch(ITLaunchOptions(skipSample: false))
    let library = LibraryScreen(app: app)
    XCTAssertTrue(library.row(0).waitForExistence(timeout: 5))
    library.revealSwipeActions(ofRow: 0)
    element(.libraryDelete).tap()
    element(.libraryDeleteConfirm).tap()
    XCTAssertTrue(library.isShowingEmptyState())

    relaunch(ITLaunchOptions(resetStore: false, skipSample: false))

    XCTAssertTrue(LibraryScreen(app: app).isShowingEmptyState())
  }

  @MainActor
  func testTappingRowOpensDetailWithStartAndEdit() {
    launch(ITLaunchOptions(skipSample: false))
    let library = LibraryScreen(app: app)
    XCTAssertTrue(library.row(0).waitForExistence(timeout: 5))

    library.openDetail(row: 0)

    XCTAssertTrue(element(.libraryDetailStart).waitForExistence(timeout: 5))
    XCTAssertTrue(element(.libraryDetailEdit).exists)
  }

  @MainActor
  func testDetailSheetStartIsHittableAtLargestTextSize() {
    launch(
      ITLaunchOptions(
        skipSample: false, contentSizeCategory: "UICTContentSizeCategoryAccessibilityXXXL"))
    let library = LibraryScreen(app: app)
    XCTAssertTrue(library.row(0).waitForExistence(timeout: 5))

    library.openDetail(row: 0)

    let start = element(.libraryDetailStart)
    XCTAssertTrue(start.waitForExistence(timeout: 5))
    XCTAssertTrue(start.isHittable)
    XCTAssertTrue(element(.libraryDetailEdit).isHittable)
  }
}
