//
//  RoutineRowView.swift
//  IntervalTimer
//
//  Purpose: Draws one routine in the library list.
//  Owner: T10 Library feature
//  Depends on: LibraryViewModel, AccessibilityID
//  Must not import: n/a
//

import SwiftUI

/// A list row with the routine name and total duration.
struct RoutineRowView: View {
  /// The data to show.
  let row: LibraryViewModel.Row
  /// The zero-based position in the list, used for identifiers.
  let index: Int

  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  var body: some View {
    // Stack name over total at accessibility sizes so a long name keeps the full width.
    let layout =
      dynamicTypeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
      : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
    layout {
      VStack(alignment: .leading, spacing: 2) {
        Text(row.name)
          .font(.headline)
          .accessibilityIdentifier(AccessibilityID.libraryRowName(index: index).identifier)
        if let structure = row.structure {
          Text(structure)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .accessibilityIdentifier(
              AccessibilityID.libraryRowStructure(index: index).identifier)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      Text(row.total)
        .font(.body.monospacedDigit())
        .foregroundStyle(.secondary)
        .accessibilityLabel(LibraryStrings.totalAccessibility(row.total))
        .accessibilityIdentifier(AccessibilityID.libraryRowTotal(index: index).identifier)
    }
    .padding(.vertical, 4)
    .contentShape(Rectangle())
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier(AccessibilityID.libraryRow(index: index).identifier)
  }
}
