//
//  EditorStrings.swift
//  IntervalTimer
//
//  Purpose: Single home for the user-visible text of the editor feature.
//  Owner: T11 Editor feature
//  Depends on: ValidationIssue, Limits, Cue, SoundID
//  Must not import: SwiftUI
//

import IntervalCore

/// User-visible strings of the editor, in sentence case.
enum EditorStrings {
  static let newTitle = "New routine"
  static let editTitle = "Edit routine"
  static let save = "Save"
  static let cancel = "Cancel"
  static let nameSection = "Name"
  static let namePlaceholder = "Routine name"
  static let warmupSection = "Warmup"
  static let warmupToggle = "Warmup"
  static let cooldownSection = "Cooldown"
  static let cooldownToggle = "Cooldown"
  static let cycleCount = "Repeat"
  static let addInterval = "Add interval"
  static let addCycle = "Add cycle"
  static let cycleNamePlaceholder = "Name (optional)"
  static let duplicateCycle = "Duplicate cycle"
  static let deleteCycle = "Delete cycle"
  static let moveCycleUp = "Move cycle up"
  static let moveCycleDown = "Move cycle down"
  static let cycleActions = "Cycle actions"
  static let deleteCycleConfirm = "Delete cycle"
  static let deleteCycleMessage = "Its intervals will be removed."
  static let labelPlaceholder = "Label"
  static let minutesUnit = "min"
  static let secondsUnit = "sec"
  static let cueRow = "Cue"
  static let cueModeSound = "Sound"
  static let cueModeSpeak = "Speak label"
  static let cuePickerTitle = "Cue"
  static let cueSpeakFooter = "The interval label is read aloud when the interval starts."
  static let discardTitle = "Discard changes?"
  static let discard = "Discard changes"
  static let keepEditing = "Keep editing"
  static let saveFailedTitle = "Could not save"
  static let saveFailedMessage = "The routine could not be saved. Try again."
  static let ok = "OK"
  static let moveUp = "Move up"
  static let moveDown = "Move down"
  static let removeInterval = "Remove interval"

  /// The footer text showing the live total, for example `Total 11:00`.
  static func total(_ formatted: String) -> String { "Total \(formatted)" }

  /// The positional cycle title, for example `Cycle 2`.
  static func cycleTitle(index: Int) -> String { "Cycle \(index + 1)" }

  /// The title of the delete-cycle confirmation, for example `Delete Cycle 2?`.
  static func deleteCycleTitle(_ title: String) -> String { "Delete \(title)?" }

  /// The derived time caption of a cycle, for example `Repeats 5 times, 1:00 each, 5:00 total`.
  static func cycleSummary(repeatCount: Int, round: String, total: String) -> String {
    repeatCount == 1
      ? "Runs once, \(total)"
      : "Repeats \(repeatCount) times, \(round) each, \(total) total"
  }

  /// The name of a cycle interval slot for VoiceOver, for example `Interval 2`.
  static func intervalName(index: Int) -> String { "Interval \(index + 1)" }

  /// The VoiceOver name of an interval, prefixed with its cycle when the routine has several.
  static func intervalName(cycle: Int, index: Int, isOnlyCycle: Bool) -> String {
    isOnlyCycle
      ? intervalName(index: index) : "\(cycleTitle(index: cycle)) interval \(index + 1)"
  }

  /// The cycle count row text, for example `8 times`.
  static func cycleCountValue(_ count: Int) -> String { count == 1 ? "1 time" : "\(count) times" }

  /// The one-line summary of a cue shown on the interval row.
  static func cueSummary(_ cue: Cue) -> String {
    switch cue {
    case .sound(let sound): sound.displayName
    case .speak: cueModeSpeak
    }
  }

  /// The red caption for one invalid reason of a labelled text field.
  static func message(for reason: ValidationIssue.Reason, field: ValidationIssue.Field) -> String {
    switch (field, reason) {
    case (.cycles, .belowMinimum), (.cycles, .empty):
      return "Add at least \(Limits.cyclesPerRoutine.lowerBound) cycle."
    case (.cycles, _):
      return "Use at most \(Limits.cyclesPerRoutine.upperBound) cycles."
    case (.cycleCount, .belowMinimum):
      return "Repeat at least \(Limits.cycleCount.lowerBound) time."
    case (.cycleCount, _):
      return "Repeat at most \(Limits.cycleCount.upperBound) times."
    case (.cycleIntervals, .belowMinimum), (.cycleIntervals, .empty):
      return "Add at least \(Limits.intervalsPerCycle.lowerBound) interval."
    case (.cycleIntervals, _):
      return "Use at most \(Limits.intervalsPerCycle.upperBound) intervals."
    case (.interval(_, .duration), .belowMinimum):
      return "Duration must be at least 0:01."
    case (.interval(_, .duration), _):
      return "Duration must be at most 59:59."
    case (_, .empty):
      return "Enter a name or label."
    case (_, .tooLong):
      return "Use at most \(Limits.labelLength.upperBound) characters."
    case (_, .belowMinimum), (_, .aboveMaximum):
      return "Value is out of range."
    }
  }
}
