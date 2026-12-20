//
//  PlaceholderRunView.swift
//  IntervalTimer
//
//  Purpose: Stand-in for the run screen until T12 replaces it.
//  Owner: T10 Library feature
//  Depends on: AccessibilityID
//  Must not import: n/a
//

import IntervalCore
import SwiftUI

/// Temporary run screen. T12 swaps this for the real run screen at its call site in ``LibraryView``.
struct PlaceholderRunView: View {
  /// The routine to run.
  let routine: RoutineSpec
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    VStack(spacing: 16) {
      Text(routine.name).font(.title)
      Button(LibraryStrings.close) { dismiss() }
        .accessibilityIdentifier(AccessibilityID.runStop.identifier)
    }
  }
}
