//
//  PlaceholderEditorView.swift
//  IntervalTimer
//
//  Purpose: Stand-in for the editor screen until T11 replaces it.
//  Owner: T10 Library feature
//  Depends on: AccessibilityID
//  Must not import: n/a
//

import IntervalCore
import SwiftUI

/// Temporary editor screen. T11 swaps this for the real editor at its call site in ``LibraryView``.
struct PlaceholderEditorView: View {
  /// The routine to edit, or `nil` to create a new one.
  let routine: RoutineSpec?
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationStack {
      Text(routine?.name ?? "New routine")
        .navigationTitle("Editor")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button(LibraryStrings.cancel) { dismiss() }
              .accessibilityIdentifier(AccessibilityID.editorCancel.identifier)
          }
        }
    }
  }
}
