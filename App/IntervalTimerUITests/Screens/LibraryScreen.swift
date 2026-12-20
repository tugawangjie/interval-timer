//
//  LibraryScreen.swift
//  IntervalTimerUITests
//
//  Purpose: Page object for the routine library.
//  Owner: T09 UI test infrastructure
//  Depends on: AccessibilityID
//  Must not import: n/a
//

import XCTest

/// Page object for the library screen, built only on ``AccessibilityID``.
@MainActor
struct LibraryScreen {
  let app: XCUIApplication

  /// The empty state shown when no routines exist.
  var emptyState: XCUIElement { find(.libraryEmptyState) }
  /// The routine list.
  var list: XCUIElement { find(.libraryList) }
  /// The toolbar "+" button.
  var addButton: XCUIElement { find(.libraryAdd) }
  /// The empty-state create button.
  var emptyCreateButton: XCUIElement { find(.libraryEmptyCreate) }

  /// The row at a zero-based position.
  func row(_ index: Int) -> XCUIElement { find(.libraryRow(index: index)) }
  /// The name text of the row at a zero-based position.
  func rowName(_ index: Int) -> XCUIElement { find(.libraryRowName(index: index)) }
  /// The total duration text of the row at a zero-based position.
  func rowTotal(_ index: Int) -> XCUIElement { find(.libraryRowTotal(index: index)) }

  /// Whether the empty state appears within the timeout.
  func isShowingEmptyState(timeout: TimeInterval = 5) -> Bool {
    emptyState.waitForExistence(timeout: timeout)
  }

  /// Taps the toolbar "+" button.
  func tapAdd() { addButton.tap() }

  /// Opens the detail sheet of a row.
  func openDetail(row index: Int) { row(index).tap() }

  /// Taps Start in the routine detail sheet.
  func tapDetailStart() { find(.libraryDetailStart).tap() }

  /// Taps Edit in the routine detail sheet.
  func tapDetailEdit() { find(.libraryDetailEdit).tap() }

  /// Deletes the row at an index through its swipe action and confirms.
  func deleteRow(_ index: Int) {
    row(index).swipeLeft()
    find(.libraryDelete).tap()
    find(.libraryDeleteConfirm).tap()
  }

  /// Duplicates the row at an index through its swipe action.
  func duplicateRow(_ index: Int) {
    row(index).swipeLeft()
    find(.libraryDuplicate).tap()
  }

  private func find(_ id: AccessibilityID) -> XCUIElement {
    app.descendants(matching: .any).matching(identifier: id.identifier).firstMatch
  }
}
