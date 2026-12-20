//
//  PlaceholderScreen.swift
//  IntervalTimer
//
//  Purpose: Temporary home screen until the library lands (T10).
//  Owner: T01 Scaffold (plan.md 3)
//  Depends on: none
//  Must not import: n/a
//

import IntervalCore
import SwiftUI

/// Stand-in home screen. Shows the app name; carries no behavior.
struct PlaceholderScreen: View {
  /// Whether the store has no routines; shows the empty-state text the library will own (T10).
  let isLibraryEmpty: Bool

  var body: some View {
    VStack(spacing: 8) {
      Text("Interval Timer")
        .font(.largeTitle)
        .accessibilityIdentifier("placeholder.title")
      if isLibraryEmpty {
        Text("No routines yet")
          .accessibilityIdentifier(AccessibilityID.libraryEmptyState.identifier)
      }
    }
  }
}
