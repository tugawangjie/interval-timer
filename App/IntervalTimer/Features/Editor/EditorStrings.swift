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
  static let cycleSection = "Cycle"
  static let cycleCount = "Repeat"
  static let addInterval = "Add interval"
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

  /// The name of a cycle interval slot for VoiceOver, for example `Interval 2`.
  static func intervalName(index: Int) -> String { "Interval \(index + 1)" }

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
