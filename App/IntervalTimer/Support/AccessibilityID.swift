//
//  AccessibilityID.swift
//  IntervalTimer
//
//  Purpose: Single source of every accessibility identifier used by views and UI tests.
//  Owner: T02 Contracts (plan.md 4.9); feature tasks append cases to their own section
//  Depends on: none
//  Must not import: SwiftUI, UIKit, IntervalCore (this file is also compiled into the UI test target)
//

import Foundation

/// An accessibility identifier. Views and UI tests use ``identifier`` and never inline strings.
///
/// Format: `<screen>.<element>[.<qualifier>]`, see `docs/CONVENTIONS.md`. Qualifiers are
/// zero-based list indexes or model ids, never display text.
public enum AccessibilityID: Hashable, Sendable {
  /// Which interval of a routine an editor control belongs to.
  public enum Slot: Hashable, Sendable {
    /// The warmup interval.
    case warmup
    /// The cooldown interval.
    case cooldown
    /// The interval at zero-based `index` inside the cycle at zero-based position `cycle`.
    case cycle(cycle: Int, index: Int)

    /// An interval of the first cycle. Shorthand for `.cycle(cycle: 0, index: index)`.
    public static func cycle(index: Int) -> Slot { .cycle(cycle: 0, index: index) }

    /// The identifier segment for this slot, for example `warmup` or `cycle.1.interval.2`.
    fileprivate var segment: String {
      switch self {
      case .warmup: return "warmup"
      case .cooldown: return "cooldown"
      case .cycle(let cycle, let index): return "cycle.\(cycle).interval.\(index)"
      }
    }
  }

  /// A control inside one interval's editor section.
  public enum IntervalControl: String, Hashable, Sendable {
    /// Label text field.
    case label
    /// Minutes wheel of the duration picker.
    case minutes
    /// Seconds wheel of the duration picker.
    case seconds
    /// Row that opens the cue picker.
    case cue
    /// Red caption shown when the interval has a validation issue.
    case issue
    /// Delete button (cycle intervals only).
    case remove
    /// Drag handle (cycle intervals only).
    case reorder
  }

  /// A control of one cycle section in the editor.
  public enum CycleControl: String, Hashable, Sendable {
    /// Optional cycle name text field.
    case name
    /// Red caption under the name when it is invalid.
    case nameIssue
    /// Repeat stepper.
    case repeatStepper = "repeat"
    /// Text showing the current repeat count.
    case repeatValue
    /// Red caption under the repeat stepper when it is invalid.
    case repeatIssue
    /// Derived caption with the repeat count, round time, and cycle total.
    case summary
    /// "Add interval" button of this cycle.
    case add
    /// Red caption for the cycle as a whole, for example too many intervals.
    case issue
    /// The overflow menu holding duplicate, move, and delete.
    case menu
    /// Menu item that duplicates the cycle.
    case duplicate
    /// Menu item that moves the cycle one position earlier.
    case moveUp
    /// Menu item that moves the cycle one position later.
    case moveDown
    /// Menu item that deletes the cycle.
    case delete
  }

  // MARK: Library

  /// The routine list.
  case libraryList
  /// The empty state shown when no routines exist.
  case libraryEmptyState
  /// The "create routine" button in the empty state.
  case libraryEmptyCreate
  /// The toolbar "+" button.
  case libraryAdd
  /// A routine row, by zero-based position in the list.
  case libraryRow(index: Int)
  /// A routine row, by routine id.
  case libraryRowID(UUID)
  /// The routine name inside the row at this index.
  case libraryRowName(index: Int)
  /// The formatted total duration inside the row at this index.
  case libraryRowTotal(index: Int)
  /// The structure line, for example `2 cycles`, inside the row at this index. Absent for one cycle.
  case libraryRowStructure(index: Int)
  /// The swipe action that duplicates a routine.
  case libraryDuplicate
  /// The swipe action that deletes a routine.
  case libraryDelete
  /// The destructive button in the delete confirmation.
  case libraryDeleteConfirm
  /// The cancel button in the delete confirmation.
  case libraryDeleteCancel
  /// The Start button in the routine detail sheet.
  case libraryDetailStart
  /// The Edit button in the routine detail sheet.
  case libraryDetailEdit

  // MARK: Editor

  /// The routine name text field.
  case editorName
  /// The red caption under the name field when it is invalid.
  case editorNameIssue
  /// The warmup on/off toggle.
  case editorWarmupToggle
  /// The cooldown on/off toggle.
  case editorCooldownToggle
  /// A control of one interval.
  case editorInterval(Slot, IntervalControl)
  /// A control of the cycle at this zero-based position.
  case editorCycle(Int, CycleControl)
  /// The "Add cycle" button.
  case editorAddCycle
  /// The red caption near "Add cycle" when the number of cycles is invalid.
  case editorCyclesIssue
  /// The destructive button in the delete-cycle confirmation.
  case editorCycleDeleteConfirm
  /// The cancel button in the delete-cycle confirmation.
  case editorCycleDeleteCancel
  /// The live total duration text.
  case editorTotal
  /// The Save button.
  case editorSave
  /// The Cancel button.
  case editorCancel
  /// The destructive button in the discard-changes confirmation.
  case editorDiscardConfirm
  /// The keep-editing button in the discard-changes confirmation.
  case editorDiscardCancel

  // MARK: Cue picker

  /// The Sound / Speak label segmented control.
  case cuePickerMode
  /// A sound row, by sound raw value (see `SoundID`), for example `bell`.
  case cuePickerSound(String)

  // MARK: Run

  /// The current interval label.
  case runLabel
  /// The large remaining-time countdown.
  case runCountdown
  /// The "Next: ..." text.
  case runNext
  /// The Pause button, shown while running.
  case runPause
  /// The Resume button, shown while paused.
  case runResume
  /// The Stop button.
  case runStop
  /// The destructive button in the stop confirmation.
  case runStopConfirm
  /// The cancel button in the stop confirmation.
  case runStopCancel

  // MARK: Done

  /// The total workout time on the Done screen.
  case doneTotal
  /// The "Back to Library" button.
  case doneBack

  // MARK: Test hooks

  /// Hidden element listing fired cues, for example `sound:bell:A,speak:B,finish`.
  case cueLog
  /// Hidden element listing Live Activity calls recorded by the fake controller.
  case liveActivityLog

  /// The identifier string assigned to the element.
  public var identifier: String {
    switch self {
    case .libraryList: return "library.list"
    case .libraryEmptyState: return "library.emptyState"
    case .libraryEmptyCreate: return "library.emptyCreate"
    case .libraryAdd: return "library.add"
    case .libraryRow(let index): return "library.row.\(index)"
    case .libraryRowID(let id): return "library.row.id.\(id.uuidString)"
    case .libraryRowName(let index): return "library.row.\(index).name"
    case .libraryRowTotal(let index): return "library.row.\(index).total"
    case .libraryRowStructure(let index): return "library.row.\(index).structure"
    case .libraryDuplicate: return "library.duplicate"
    case .libraryDelete: return "library.delete"
    case .libraryDeleteConfirm: return "library.deleteConfirm"
    case .libraryDeleteCancel: return "library.deleteCancel"
    case .libraryDetailStart: return "library.detail.start"
    case .libraryDetailEdit: return "library.detail.edit"
    case .editorName: return "editor.name"
    case .editorNameIssue: return "editor.name.issue"
    case .editorWarmupToggle: return "editor.warmup.toggle"
    case .editorCooldownToggle: return "editor.cooldown.toggle"
    case .editorInterval(let slot, let control):
      return "editor.\(slot.segment).\(control.rawValue)"
    case .editorCycle(let cycle, let control): return "editor.cycle.\(cycle).\(control.rawValue)"
    case .editorAddCycle: return "editor.addCycle"
    case .editorCyclesIssue: return "editor.cycles.issue"
    case .editorCycleDeleteConfirm: return "editor.cycleDeleteConfirm"
    case .editorCycleDeleteCancel: return "editor.cycleDeleteCancel"
    case .editorTotal: return "editor.total"
    case .editorSave: return "editor.save"
    case .editorCancel: return "editor.cancel"
    case .editorDiscardConfirm: return "editor.discardConfirm"
    case .editorDiscardCancel: return "editor.discardCancel"
    case .cuePickerMode: return "cuePicker.mode"
    case .cuePickerSound(let sound): return "cuePicker.sound.\(sound)"
    case .runLabel: return "run.label"
    case .runCountdown: return "run.countdown"
    case .runNext: return "run.next"
    case .runPause: return "run.pause"
    case .runResume: return "run.resume"
    case .runStop: return "run.stop"
    case .runStopConfirm: return "run.stopConfirm"
    case .runStopCancel: return "run.stopCancel"
    case .doneTotal: return "done.total"
    case .doneBack: return "done.back"
    case .cueLog: return "cue.log"
    case .liveActivityLog: return "liveActivity.log"
    }
  }
}
