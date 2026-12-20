//
//  DurationPickerView.swift
//  IntervalTimer
//
//  Purpose: Minutes and seconds wheel picker that edits a duration in whole seconds.
//  Owner: T11 Editor feature (plan.md 4.8)
//  Depends on: AccessibilityID, EditorStrings
//  Must not import: n/a
//

import SwiftUI

/// Two wheels, minutes 0-59 and seconds 0-59, bound to a duration in seconds.
struct DurationPickerView: View {
  /// The duration in whole seconds.
  @Binding var seconds: Int
  /// The interval these wheels belong to, for accessibility identifiers.
  let slot: AccessibilityID.Slot
  /// Whether the duration is invalid, which highlights the unit labels.
  let isInvalid: Bool
  /// A VoiceOver name for the interval, for example `Warmup`.
  let accessibilityName: String

  var body: some View {
    HStack(spacing: 0) {
      wheel(
        values: 0...59,
        selection: Binding(
          get: { seconds / 60 },
          set: { seconds = $0 * 60 + seconds % 60 }),
        unit: EditorStrings.minutesUnit, control: .minutes)
      wheel(
        values: 0...59,
        selection: Binding(
          get: { seconds % 60 },
          set: { seconds = (seconds / 60) * 60 + $0 }),
        unit: EditorStrings.secondsUnit, control: .seconds)
    }
    .frame(height: 100)
  }

  private func wheel(
    values: ClosedRange<Int>, selection: Binding<Int>, unit: String,
    control: AccessibilityID.IntervalControl
  ) -> some View {
    HStack(spacing: 0) {
      Picker(unit, selection: selection) {
        ForEach(values, id: \.self) { value in
          Text("\(value)").tag(value)
        }
      }
      .pickerStyle(.wheel)
      .labelsHidden()
      .accessibilityLabel("\(accessibilityName) \(unit)")
      .accessibilityIdentifier(AccessibilityID.editorInterval(slot, control).identifier)
      Text(unit)
        .font(.subheadline)
        .foregroundStyle(isInvalid ? Color.red : Color.secondary)
        .accessibilityHidden(true)
    }
    .frame(maxWidth: .infinity)
    .clipped()
  }
}
