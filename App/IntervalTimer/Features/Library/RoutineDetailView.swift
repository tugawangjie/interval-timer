//
//  RoutineDetailView.swift
//  IntervalTimer
//
//  Purpose: Detail sheet of a routine with Start and Edit actions.
//  Owner: T10 Library feature (plan.md 4.8)
//  Depends on: RoutineSpec, DurationFormatter, AccessibilityID
//  Must not import: n/a
//

import IntervalCore
import SwiftUI

/// Sheet shown when a library row is tapped.
struct RoutineDetailView: View {
  /// The routine shown.
  let routine: RoutineSpec
  /// Called when Start is tapped.
  let onStart: () -> Void
  /// Called when Edit is tapped.
  let onEdit: () -> Void
  /// Called when the sheet is closed without choosing an action.
  let onClose: () -> Void

  var body: some View {
    NavigationStack {
      VStack(spacing: 24) {
        VStack(spacing: 4) {
          Text(LibraryStrings.total)
            .font(.subheadline)
            .foregroundStyle(.secondary)
          Text(DurationFormatter.string(from: routine.totalDuration))
            .font(.system(.largeTitle, design: .rounded).monospacedDigit().weight(.semibold))
          if let structure = LibraryStrings.structure(cycleCount: routine.cycles.count) {
            Text(structure)
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        }
        .accessibilityElement(children: .combine)
        VStack(spacing: 12) {
          Button(action: onStart) {
            Label(LibraryStrings.start, systemImage: "play.fill")
              .frame(maxWidth: .infinity)
          }
          .buttonStyle(.borderedProminent)
          .accessibilityIdentifier(AccessibilityID.libraryDetailStart.identifier)
          Button(action: onEdit) {
            Label(LibraryStrings.edit, systemImage: "pencil")
              .frame(maxWidth: .infinity)
          }
          .buttonStyle(.bordered)
          .accessibilityIdentifier(AccessibilityID.libraryDetailEdit.identifier)
        }
        .controlSize(.large)
        Spacer(minLength: 0)
      }
      .padding(.horizontal, 16)
      .padding(.top, 16)
      .navigationTitle(routine.name)
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button(LibraryStrings.close, action: onClose)
        }
      }
    }
    .presentationDetents([.medium, .large])
  }
}
