//
//  EditorTests.swift
//  IntervalTimerUITests
//
//  Purpose: End-to-end tests of the routine editor (AC 1 and AC 2, reorder, totals, preview, discard).
//  Owner: T11 Editor feature
//  Depends on: ITUITestCase, EditorScreen, LibraryScreen
//  Must not import: n/a
//

import XCTest

final class EditorTests: ITUITestCase {
  private let wait: TimeInterval = 20

  @MainActor
  private func openNewRoutine(_ options: ITLaunchOptions = ITLaunchOptions()) -> EditorScreen {
    launch(options)
    let library = LibraryScreen(app: app)
    XCTAssertTrue(library.emptyCreateButton.waitForExistence(timeout: wait))
    library.openEditorFromEmptyState()
    let editor = EditorScreen(app: app)
    XCTAssertTrue(editor.nameField.waitForExistence(timeout: wait))
    return editor
  }

  @MainActor
  func test_createSampleRoutineAndPersistAcrossRelaunch() {
    let editor = openNewRoutine()

    editor.setName("Jump Rope HIIT")
    editor.setWarmup(enabled: true)
    editor.setLabel("Warmup", for: .warmup)
    editor.setDuration(minutes: 2, seconds: 0, for: .warmup)
    editor.setLabel("Fast skip", for: .cycle(index: 0))
    editor.setDuration(minutes: 0, seconds: 40, for: .cycle(index: 0))
    editor.tapAddInterval()
    editor.setLabel("Rest", for: .cycle(index: 1))
    editor.setDuration(minutes: 0, seconds: 20, for: .cycle(index: 1))
    for _ in 1..<8 { editor.incrementRepeat() }
    editor.setCooldown(enabled: true)
    editor.setLabel("Cooldown", for: .cooldown)
    editor.setDuration(minutes: 1, seconds: 0, for: .cooldown)

    // The total updates a beat after the last wheel settles, so wait for it.
    let total = NSPredicate(format: "label CONTAINS %@", "11:00")
    XCTAssertEqual(
      XCTWaiter().wait(
        for: [XCTNSPredicateExpectation(predicate: total, object: editor.total)], timeout: wait),
      .completed)
    XCTAssertTrue(editor.waitForSave(enabled: true))
    editor.tapSave()

    let library = LibraryScreen(app: app)
    XCTAssertTrue(library.rowName(0).waitForExistence(timeout: wait))
    XCTAssertEqual(library.rowName(0).label, "Jump Rope HIIT")
    XCTAssertEqual(library.rowTotal(0).label, "Total 11:00")

    relaunch()

    XCTAssertTrue(library.rowName(0).waitForExistence(timeout: wait))
    XCTAssertEqual(library.rowName(0).label, "Jump Rope HIIT")
    XCTAssertEqual(library.rowTotal(0).label, "Total 11:00")
  }

  @MainActor
  func test_invalidFields_disableSave() {
    let editor = openNewRoutine()
    XCTAssertTrue(editor.waitForSave(enabled: true))

    editor.setDuration(minutes: 0, seconds: 0, for: .cycle(index: 0))
    XCTAssertTrue(editor.waitForSave(enabled: false))
    XCTAssertTrue(
      editor.reveal(.editorInterval(.cycle(index: 0), .issue)).waitForExistence(timeout: wait))
    editor.setDuration(minutes: 0, seconds: 30, for: .cycle(index: 0))
    XCTAssertTrue(editor.waitForSave(enabled: true))

    editor.clearText(of: editor.reveal(.editorInterval(.cycle(index: 0), .label)))
    XCTAssertTrue(editor.waitForSave(enabled: false))
    XCTAssertTrue(
      editor.reveal(.editorInterval(.cycle(index: 0), .issue)).waitForExistence(timeout: wait))
    editor.setLabel("Work", for: .cycle(index: 0))
    XCTAssertTrue(editor.waitForSave(enabled: true))

    editor.clearText(of: editor.reveal(.editorName))
    XCTAssertTrue(editor.waitForSave(enabled: false))
    XCTAssertTrue(element(.editorNameIssue).waitForExistence(timeout: wait))
  }

  @MainActor
  func test_cycleCountStepper_stopsAtLimits() {
    let editor = openNewRoutine()
    let stepper = editor.repeatStepper(cycle: 0)
    let decrement = stepper.buttons.element(boundBy: 0)
    let increment = stepper.buttons.element(boundBy: 1)

    decrement.tap()
    XCTAssertEqual(stepper.value as? String, "1 time", "Cycle count 0 is unreachable")
    for _ in 1..<99 { increment.tap() }
    increment.tap()

    XCTAssertEqual(stepper.value as? String, "99 times", "Cycle count 100 is unreachable")
    XCTAssertTrue(editor.waitForSave(enabled: true))
  }

  @MainActor
  func test_reorderIntervals_changesOrder() {
    let editor = openNewRoutine()
    editor.setLabel("First", for: .cycle(index: 0))
    editor.tapAddInterval()
    editor.setLabel("Second", for: .cycle(index: 1))
    // The keyboard would cover the second row's handle.
    editor.dismissKeyboard()

    let handle = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Reorder'")).element(
      boundBy: 0)
    XCTAssertTrue(handle.waitForExistence(timeout: wait))
    let target = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Reorder'")).element(
      boundBy: 1)
    let first = element(.editorInterval(.cycle(index: 0), .label))
    let predicate = NSPredicate(format: "value == %@", "Second")
    // A drag that starts before the list settles is ignored, so repeat it until the order changes.
    for _ in 0..<3 {
      handle.press(forDuration: 0.6, thenDragTo: target)
      let moved = XCTNSPredicateExpectation(predicate: predicate, object: first)
      if XCTWaiter().wait(for: [moved], timeout: 5) == .completed { break }
    }

    XCTAssertEqual(first.value as? String, "Second")
    XCTAssertEqual(
      element(.editorInterval(.cycle(index: 1), .label)).value as? String, "First")
  }

  @MainActor
  func test_toggleWarmupAndCooldown_updatesTotal() {
    let editor = openNewRoutine()
    XCTAssertTrue(editor.total.label.contains("0:30"))

    editor.setWarmup(enabled: true)
    XCTAssertTrue(editor.total.label.contains("1:30"))

    editor.setCooldown(enabled: true)
    XCTAssertTrue(editor.total.label.contains("2:30"))

    editor.setWarmup(enabled: false)
    XCTAssertTrue(editor.total.label.contains("1:30"))
  }

  @MainActor
  func test_soundPreview_playsSelectedSound() {
    let editor = openNewRoutine(ITLaunchOptions(cueLog: true))

    editor.openCuePicker(for: .cycle(index: 0))
    editor.chooseSound("gong")

    XCTAssertTrue(element(.cueLog).waitForExistence(timeout: wait))
    XCTAssertTrue(cueLog.contains("sound:gong"))
    XCTAssertFalse(cueLog.contains("speak"))
  }

  @MainActor
  func test_cancelWithChanges_asksToDiscard() {
    let editor = openNewRoutine()
    editor.setName("Changed")

    editor.tapCancel()
    XCTAssertTrue(element(.editorDiscardCancel).waitForExistence(timeout: wait))
    element(.editorDiscardCancel).tap()
    XCTAssertTrue(editor.nameField.exists, "Keep editing stays in the editor")

    editor.tapCancel()
    editor.confirmDiscard()
    XCTAssertTrue(LibraryScreen(app: app).emptyState.waitForExistence(timeout: wait))
  }

  @MainActor
  func test_cancelWithoutChanges_closesWithoutAsking() {
    let editor = openNewRoutine()

    editor.tapCancel()

    XCTAssertTrue(LibraryScreen(app: app).emptyState.waitForExistence(timeout: wait))
  }
}
