//
//  IntervalEditorRow.swift
//  IntervalTimer
//
//  Purpose: Editable fields of one interval: label, duration wheels, cue, and its issue caption.
//  Owner: T11 Editor feature (plan.md 4.8)
//  Depends on: IntervalSpec, DurationPickerView, CuePickerView, AccessibilityID
//  Must not import: n/a
//

import IntervalCore
import SwiftUI

/// The fields of one warmup, cooldown, or cycle interval.
struct IntervalEditorRow: View {
  /// The interval being edited.
  @Binding var interval: IntervalSpec
  /// Which interval this is, for accessibility identifiers.
  let slot: AccessibilityID.Slot
  /// A VoiceOver name, for example `Warmup` or `Interval 2`.
  let accessibilityName: String
  /// The red caption, or `nil` when the interval is valid.
  let issueMessage: String?
  /// Whether the label is invalid.
  let isLabelInvalid: Bool
  /// Whether the duration is invalid.
  let isDurationInvalid: Bool
  /// Plays a sound preview from the cue picker.
  let preview: (SoundID) -> Void
  /// Called when the remove button is tapped; `nil` hides the button.
  let remove: (() -> Void)?

  @State private var isShowingCuePicker = false

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        TextField(EditorStrings.labelPlaceholder, text: $interval.label)
          .foregroundStyle(isLabelInvalid ? Color.red : Color.primary)
          .accessibilityLabel("\(accessibilityName) label")
          .accessibilityIdentifier(AccessibilityID.editorInterval(slot, .label).identifier)
        if let remove {
          Button(role: .destructive, action: remove) {
            Image(systemName: "minus.circle.fill")
          }
          .buttonStyle(.borderless)
          .accessibilityLabel("\(EditorStrings.removeInterval) \(accessibilityName)")
          .accessibilityIdentifier(AccessibilityID.editorInterval(slot, .remove).identifier)
        }
      }
      DurationPickerView(
        seconds: $interval.duration, slot: slot, isInvalid: isDurationInvalid,
        accessibilityName: accessibilityName)
      // A button rather than a link: rows are in edit mode for reordering, which disables links.
      Button {
        isShowingCuePicker = true
      } label: {
        // At large Dynamic Type the summary would wrap mid-word, so stack it under the title instead.
        ViewThatFits(in: .horizontal) {
          HStack {
            Text(EditorStrings.cueRow).foregroundStyle(.primary)
            Spacer()
            cueSummaryText.lineLimit(1).fixedSize(horizontal: true, vertical: false)
            cueChevron
          }
          VStack(alignment: .leading, spacing: 2) {
            HStack {
              Text(EditorStrings.cueRow).foregroundStyle(.primary)
              Spacer()
              cueChevron
            }
            cueSummaryText
          }
        }
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityIdentifier(AccessibilityID.editorInterval(slot, .cue).identifier)
      .navigationDestination(isPresented: $isShowingCuePicker) {
        CuePickerView(cue: $interval.cue, preview: preview)
      }
      if let issueMessage {
        Text(issueMessage)
          .font(.caption)
          .foregroundStyle(.red)
          .accessibilityIdentifier(AccessibilityID.editorInterval(slot, .issue).identifier)
      }
    }
    .padding(.vertical, 4)
  }

  private var cueSummaryText: some View {
    Text(EditorStrings.cueSummary(interval.cue)).foregroundStyle(.secondary)
  }

  private var cueChevron: some View {
    Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
      .foregroundStyle(.tertiary)
  }
}
