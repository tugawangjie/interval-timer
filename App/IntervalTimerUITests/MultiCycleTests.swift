//
//  MultiCycleTests.swift
//  IntervalTimerUITests
//
//  Purpose: End-to-end tests of routines with several cycles: editing, totals, library, and a full run.
//  Owner: Multiple cycles (ADR 0002)
//  Depends on: ITUITestCase, EditorScreen, LibraryScreen, RunScreen, DoneScreen
//  Must not import: n/a
//

import XCTest

/// Tests built on the `twocycle` fixture: 2 x [A1 5s, A2 5s] then 1 x [B1 1s], total 0:21.
final class MultiCycleTests: ITUITestCase {
  private let wait: TimeInterval = 20

  @MainActor
  private func openFixtureInEditor() -> EditorScreen {
    launch(ITLaunchOptions(fixture: "twocycle"))
    let library = LibraryScreen(app: app)
    XCTAssertTrue(library.row(0).waitForExistence(timeout: wait))
    library.openDetail(row: 0)
    XCTAssertTrue(element(.libraryDetailEdit).waitForExistence(timeout: wait))
    library.tapDetailEdit()
    let editor = EditorScreen(app: app)
    XCTAssertTrue(editor.nameField.waitForExistence(timeout: wait))
    return editor
  }

  @MainActor
  func test_libraryRow_showsTotalAndCycleCount() {
    launch(ITLaunchOptions(fixture: "twocycle"))
    let library = LibraryScreen(app: app)

    XCTAssertTrue(library.rowName(0).waitForExistence(timeout: wait))

    XCTAssertEqual(library.rowName(0).label, "Two cycles")
    XCTAssertEqual(library.rowTotal(0).label, "Total 0:21")
    XCTAssertEqual(element(.libraryRowStructure(index: 0)).label, "2 cycles")
  }

  @MainActor
  func test_editor_showsEveryCycleWithDerivedTimes() {
    let editor = openFixtureInEditor()

    XCTAssertTrue(editor.total.label.contains("0:21"))
    XCTAssertEqual(editor.summary(cycle: 0).label, "Repeats 2 times, 0:10 each, 0:20 total")
    XCTAssertEqual(editor.summary(cycle: 1).label, "Runs once, 0:01")
    XCTAssertEqual(
      editor.reveal(.editorInterval(.cycle(cycle: 1, index: 0), .label)).value as? String, "B1")
  }

  @MainActor
  func test_editor_repeatAndDeleteCycleUpdateTheTotal() {
    let editor = openFixtureInEditor()

    editor.incrementRepeat(cycle: 0)
    XCTAssertTrue(editor.total.label.contains("0:31"))
    XCTAssertEqual(editor.summary(cycle: 0).label, "Repeats 3 times, 0:10 each, 0:30 total")

    editor.chooseFromCycleMenu(cycle: 1, .delete)
    XCTAssertTrue(element(.editorCycleDeleteConfirm).waitForExistence(timeout: wait))
    editor.confirmCycleDelete()

    XCTAssertTrue(editor.total.label.contains("0:30"))
    XCTAssertFalse(element(.editorCycle(1, .menu)).exists)
    XCTAssertTrue(editor.waitForSave(enabled: true))
  }

  @MainActor
  func test_createSecondCycleThroughTheUI_totalsAndPersists() {
    launch()
    let library = LibraryScreen(app: app)
    XCTAssertTrue(library.emptyCreateButton.waitForExistence(timeout: wait))
    library.openEditorFromEmptyState()
    let editor = EditorScreen(app: app)
    XCTAssertTrue(editor.nameField.waitForExistence(timeout: wait))

    editor.setName("Blocks")
    editor.setLabel("Work", for: .cycle(cycle: 0, index: 0))
    editor.incrementRepeat(cycle: 0)
    editor.tapAddCycle()
    editor.setCycleName("Finisher", cycle: 1)
    editor.setLabel("Burst", for: .cycle(cycle: 1, index: 0))

    XCTAssertEqual(editor.summary(cycle: 0).label, "Repeats 2 times, 0:30 each, 1:00 total")
    XCTAssertEqual(editor.summary(cycle: 1).label, "Runs once, 0:30")
    XCTAssertTrue(editor.total.label.contains("1:30"))
    XCTAssertTrue(editor.waitForSave(enabled: true))
    editor.tapSave()

    XCTAssertTrue(library.rowName(0).waitForExistence(timeout: wait))
    XCTAssertEqual(library.rowTotal(0).label, "Total 1:30")
    XCTAssertEqual(element(.libraryRowStructure(index: 0)).label, "2 cycles")

    relaunch()

    XCTAssertTrue(library.rowName(0).waitForExistence(timeout: wait))
    XCTAssertEqual(library.rowTotal(0).label, "Total 1:30")
    XCTAssertEqual(element(.libraryRowStructure(index: 0)).label, "2 cycles")
  }

  @MainActor
  func test_run_playsEveryRoundOfEachCycleInOrder() {
    launch(ITLaunchOptions(fixture: "twocycle", cueLog: true))
    let library = LibraryScreen(app: app)
    XCTAssertTrue(library.row(0).waitForExistence(timeout: wait))
    library.openDetail(row: 0)
    XCTAssertTrue(element(.libraryDetailStart).waitForExistence(timeout: wait))
    library.tapDetailStart()
    let run = RunScreen(app: app)
    XCTAssertTrue(run.isShowing(timeout: wait))

    // Every interval before the last lasts 5 s, so pausing right after a cue is reliable.
    pause(afterCueLog: "sound:bell:A1,speak:A2", run: run)
    XCTAssertEqual(run.label.label, "A2")
    XCTAssertEqual(run.next.label, "Next: A1", "Round 1 of cycle A wraps to round 2")
    run.tapResume()

    pause(afterCueLog: "sound:bell:A1,speak:A2,sound:bell:A1,speak:A2", run: run)
    XCTAssertEqual(run.label.label, "A2")
    XCTAssertEqual(run.next.label, "Next: B1", "The last round of cycle A leads into cycle B")
    run.tapResume()

    XCTAssertTrue(DoneScreen(app: app).isShowing(timeout: wait))
    XCTAssertEqual(
      cueLog, "sound:bell:A1,speak:A2,sound:bell:A1,speak:A2,sound:chime:B1,finish")
  }

  /// Waits for the cue log to equal the value, then pauses at once.
  @MainActor
  private func pause(afterCueLog expected: String, run: RunScreen) {
    let predicate = NSPredicate(format: "label == %@", expected)
    let reached = XCTWaiter().wait(
      for: [XCTNSPredicateExpectation(predicate: predicate, object: element(.cueLog))],
      timeout: wait)
    XCTAssertEqual(reached, .completed, "Cue log was \(cueLog)")
    run.tapPause()
    XCTAssertTrue(run.resumeButton.waitForExistence(timeout: 3))
  }
}
