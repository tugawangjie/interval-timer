//
//  RunStrings.swift
//  IntervalTimer
//
//  Purpose: Every user-visible string of the run and done screens, in one place.
//  Owner: T12 Run feature
//  Depends on: none
//  Must not import: n/a
//

/// User-visible text of the run feature, in sentence case.
enum RunStrings {
  /// Prefix of the next-interval line, followed by the next label.
  static func next(_ label: String) -> String { "Next: \(label)" }
  /// Title of the Pause button.
  static let pause = "Pause"
  /// Title of the Resume button.
  static let resume = "Resume"
  /// Title of the Stop button.
  static let stop = "Stop"
  /// Title of the stop confirmation.
  static let stopTitle = "Stop workout?"
  /// Explanation in the stop confirmation.
  static let stopMessage = "Your progress will be lost."
  /// Destructive button of the stop confirmation.
  static let stopConfirm = "Stop workout"
  /// Cancel button of the stop confirmation.
  static let stopCancel = "Keep going"
  /// Caption shown over a frozen countdown.
  static let paused = "Paused"
  /// Headline of the Done screen.
  static let doneTitle = "Workout complete"
  /// Caption above the total time on the Done screen.
  static let doneCaption = "Total time"
  /// Title of the button that leaves the Done screen.
  static let backToLibrary = "Back to Library"
  /// VoiceOver label of the Pause button.
  static let pauseAccessibility = "Pause workout"
  /// VoiceOver label of the Resume button.
  static let resumeAccessibility = "Resume workout"
  /// VoiceOver label of the Stop button.
  static let stopAccessibility = "Stop workout"
}
