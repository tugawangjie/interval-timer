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

  /// Taps the empty-state create button until the editor opens.
  ///
  /// A tap that lands while the screen is still settling is dropped, so it is repeated.
  func openEditorFromEmptyState() {
    let name = find(.editorName)
    for _ in 0..<3 {
      emptyCreateButton.tap()
      if name.waitForExistence(timeout: 5) { return }
    }
  }

  /// Taps the toolbar "+" button.
  func tapAdd() { addButton.tap() }

  /// Opens the detail sheet of a row.
  ///
  /// A tap that lands while the list is still settling is ignored, so it is repeated once.
  func openDetail(row index: Int) {
    let start = find(.libraryDetailStart)
    for _ in 0..<2 {
      row(index).tap()
      if start.waitForExistence(timeout: 10) { return }
    }
  }

  /// Taps Start in the routine detail sheet.
  func tapDetailStart() { find(.libraryDetailStart).tap() }

  /// Taps Edit in the routine detail sheet.
  func tapDetailEdit() { find(.libraryDetailEdit).tap() }

  /// Swipes a row until its trailing swipe actions are on screen.
  ///
  /// A swipe that lands while the row is still settling is ignored, so it is repeated.
  func revealSwipeActions(ofRow index: Int) {
    let actions = find(.libraryDelete)
    for _ in 0..<3 {
      row(index).swipeLeft()
      if actions.waitForExistence(timeout: 3) { return }
    }
  }

  /// Deletes the row at an index through its swipe action and confirms.
  func deleteRow(_ index: Int) {
    revealSwipeActions(ofRow: index)
    find(.libraryDelete).tap()
    find(.libraryDeleteConfirm).tap()
  }

  /// Duplicates the row at an index through its swipe action.
  func duplicateRow(_ index: Int) {
    revealSwipeActions(ofRow: index)
    find(.libraryDuplicate).tap()
  }

  private func find(_ id: AccessibilityID) -> XCUIElement {
    app.descendants(matching: .any).matching(identifier: id.identifier).firstMatch
  }
}
