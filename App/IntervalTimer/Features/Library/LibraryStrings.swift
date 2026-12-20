//
//  LibraryStrings.swift
//  IntervalTimer
//
//  Purpose: Holds every user-visible string of the library feature.
//  Owner: T10 Library feature
//  Depends on: none
//  Must not import: n/a
//

import Foundation

/// User-visible text of the library screens, in sentence case.
enum LibraryStrings {
  /// Navigation title of the library.
  static let title = "Routines"
  /// Title of the empty state.
  static let emptyTitle = "No routines yet"
  /// Explanation under the empty-state title.
  static let emptyDescription = "Create a routine to start your first workout."
  /// Empty-state button that opens the editor.
  static let createRoutine = "Create routine"
  /// Accessibility label of the toolbar add button.
  static let addRoutine = "Add routine"
  /// Swipe action that copies a routine.
  static let duplicate = "Duplicate"
  /// Swipe action and confirmation button that removes a routine.
  static let delete = "Delete"
  /// Cancel button of the delete confirmation.
  static let cancel = "Cancel"
  /// Start button in the detail sheet.
  static let start = "Start"
  /// Edit button in the detail sheet.
  static let edit = "Edit"
  /// Close button of the detail sheet and placeholders.
  static let close = "Close"
  /// Message of the delete confirmation.
  static let deleteMessage = "This cannot be undone."
  /// Title of the alert shown when the store fails.
  static let errorTitle = "Something went wrong"
  /// Heading for the total in the detail sheet.
  static let total = "Total"

  /// The structure line of a routine with several cycles, for example `2 cycles`; `nil` for one.
  static func structure(cycleCount: Int) -> String? {
    cycleCount > 1 ? "\(cycleCount) cycles" : nil
  }

  /// Title of the delete confirmation for a routine.
  static func deleteTitle(name: String) -> String { "Delete \"\(name)\"?" }

  /// Label for a total duration, read by VoiceOver.
  static func totalAccessibility(_ total: String) -> String { "Total \(total)" }
}
