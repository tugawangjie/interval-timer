//
//  AcceptanceTests.swift
//  IntervalTimerUITests
//
//  Purpose: Journey tests that cross features, from creating a routine to the Done screen.
//  Owner: T13 Acceptance tests
//  Depends on: ITUITestCase, LibraryScreen, EditorScreen, RunScreen, DoneScreen
//  Must not import: n/a
//

import XCTest

/// Cross-feature journeys; per-feature behavior lives in the other test files.
final class AcceptanceTests: ITUITestCase {
  private let wait: TimeInterval = 20

  private var library: LibraryScreen { LibraryScreen(app: app) }
  private var editor: EditorScreen { EditorScreen(app: app) }
  private var run: RunScreen { RunScreen(app: app) }
  private var done: DoneScreen { DoneScreen(app: app) }

  /// Opens a row's detail sheet, taps Start and waits for the run screen.
  @MainActor
  private func startRoutine(row index: Int) {
    XCTAssertTrue(library.row(index).waitForExistence(timeout: wait))
    library.openDetail(row: index)
    XCTAssertTrue(element(.libraryDetailStart).waitForExistence(timeout: wait))
    library.tapDetailStart()
    XCTAssertTrue(run.isShowing(timeout: wait))
  }

  /// Waits until the element's label equals the value.
  @MainActor
  private func waitForLabel(_ element: XCUIElement, _ value: String) -> Bool {
    let predicate = NSPredicate(format: "label == %@", value)
    return XCTWaiter().wait(
      for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: wait)
      == .completed
  }

  @MainActor
  func test_createRoutine_runWithPause_finishAndReturnToLibrary() {
    launch(ITLaunchOptions(cueLog: true))
    XCTAssertTrue(library.emptyCreateButton.waitForExistence(timeout: wait))
    library.openEditorFromEmptyState()
    XCTAssertTrue(editor.nameField.waitForExistence(timeout: wait))
    editor.setName("Journey")
    editor.setLabel("Go", for: .cycle(index: 0))
    editor.setDuration(minutes: 0, seconds: 3, for: .cycle(index: 0))
    XCTAssertTrue(editor.waitForSave(enabled: true))
    editor.tapSave()
    XCTAssertTrue(library.rowName(0).waitForExistence(timeout: wait))
    XCTAssertEqual(library.rowName(0).label, "Journey")
    XCTAssertEqual(library.rowTotal(0).label, "Total 0:03")

    startRoutine(row: 0)
    XCTAssertTrue(waitForLabel(run.label, "Go"))
    XCTAssertEqual(run.next.label, "Next: Finish")
    run.tapPause()
    XCTAssertTrue(run.resumeButton.waitForExistence(timeout: wait))
    run.tapResume()
    XCTAssertTrue(done.isShowing(timeout: wait))

    // The pause is excluded, so the total is the three scheduled seconds.
    XCTAssertEqual(done.total.label, "0:03")
    XCTAssertTrue(cueLog.hasSuffix(":Go,finish"), cueLog)
    done.tapBack()
    XCTAssertTrue(library.rowName(0).waitForExistence(timeout: wait))
    XCTAssertEqual(library.rowName(0).label, "Journey")
  }

  @MainActor
  func test_duplicateRoutine_editCopy_runCopy() {
    launch(ITLaunchOptions(fixture: "short", cueLog: true))
    XCTAssertTrue(library.row(0).waitForExistence(timeout: wait))
    library.duplicateRow(0)
    XCTAssertTrue(library.rowName(0).waitForExistence(timeout: wait))
    XCTAssertEqual(library.rowName(0).label, "Short copy")
    XCTAssertEqual(library.rowName(1).label, "Short")

    library.openDetail(row: 0)
    XCTAssertTrue(element(.libraryDetailEdit).waitForExistence(timeout: wait))
    library.tapDetailEdit()
    XCTAssertTrue(editor.nameField.waitForExistence(timeout: wait))
    editor.setLabel("Z", for: .cycle(index: 0))
    XCTAssertTrue(editor.waitForSave(enabled: true))
    editor.tapSave()
    XCTAssertTrue(library.rowName(0).waitForExistence(timeout: wait))
    XCTAssertEqual(library.rowName(0).label, "Short copy")
    XCTAssertEqual(library.rowName(1).label, "Short", "The original is untouched")

    startRoutine(row: 0)
    XCTAssertTrue(done.isShowing(timeout: wait))

    XCTAssertEqual(
      cueLog,
      "sound:bell:Warmup,sound:bell:Z,speak:B,sound:bell:Z,speak:B,sound:chime:Cooldown,finish")
  }
}
