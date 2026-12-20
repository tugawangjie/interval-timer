//
//  AccessibilityIDTests.swift
//  IntervalTimerTests
//
//  Purpose: Guards the identifier scheme against duplicates and display-text qualifiers.
//  Owner: T02 Contracts (plan.md 4.9)
//  Depends on: AccessibilityID
//  Must not import: n/a
//

import Foundation
import Testing

@testable import IntervalTimer

struct AccessibilityIDTests {
  private let sampleIDs: [AccessibilityID] = [
    .libraryList, .libraryEmptyState, .libraryEmptyCreate, .libraryAdd,
    .libraryRow(index: 0), .libraryRow(index: 1), .libraryRowID(UUID()),
    .libraryRowName(index: 0), .libraryRowTotal(index: 0), .libraryDuplicate, .libraryDelete,
    .libraryDeleteConfirm, .libraryDeleteCancel, .libraryDetailStart, .libraryDetailEdit,
    .editorName, .editorNameIssue, .editorWarmupToggle, .editorCooldownToggle,
    .editorInterval(.warmup, .label), .editorInterval(.cooldown, .label),
    .editorInterval(.cycle(index: 0), .label), .editorInterval(.cycle(index: 1), .label),
    .editorInterval(.cycle(cycle: 1, index: 0), .label), .editorCycle(0, .repeatStepper),
    .editorCycle(1, .repeatStepper), .editorCycle(0, .add), .editorCycle(0, .delete),
    .editorCycle(0, .menu), .editorCycle(0, .summary), .editorAddCycle, .editorCyclesIssue,
    .editorCycleDeleteConfirm, .editorCycleDeleteCancel, .editorTotal, .editorSave, .editorCancel,
    .editorDiscardConfirm, .editorDiscardCancel, .cuePickerMode, .cuePickerSound("bell"),
    .runLabel, .runCountdown, .runNext, .runPause, .runResume, .runStop, .runStopConfirm,
    .runStopCancel, .doneTotal, .doneBack, .cueLog, .liveActivityLog,
  ]

  @Test("Every identifier is unique")
  func identifiersAreUnique() {
    let strings = sampleIDs.map(\.identifier)

    #expect(Set(strings).count == strings.count)
  }

  @Test("Identifiers needed by the plan exist with the documented spelling")
  func planIdentifiersExist() {
    #expect(AccessibilityID.editorSave.identifier == "editor.save")
    #expect(AccessibilityID.runCountdown.identifier == "run.countdown")
    #expect(AccessibilityID.runNext.identifier == "run.next")
    #expect(AccessibilityID.runPause.identifier == "run.pause")
    #expect(AccessibilityID.runStop.identifier == "run.stop")
    #expect(AccessibilityID.doneTotal.identifier == "done.total")
    #expect(AccessibilityID.libraryRow(index: 2).identifier == "library.row.2")
    #expect(
      AccessibilityID.editorInterval(.cycle(index: 3), .label).identifier
        == "editor.cycle.0.interval.3.label")
    #expect(
      AccessibilityID.editorInterval(.cycle(cycle: 2, index: 1), .remove).identifier
        == "editor.cycle.2.interval.1.remove")
    #expect(AccessibilityID.editorCycle(1, .repeatStepper).identifier == "editor.cycle.1.repeat")
    #expect(AccessibilityID.editorCycle(1, .add).identifier == "editor.cycle.1.add")
    #expect(AccessibilityID.editorCycle(1, .delete).identifier == "editor.cycle.1.delete")
    #expect(AccessibilityID.editorAddCycle.identifier == "editor.addCycle")
  }
}
