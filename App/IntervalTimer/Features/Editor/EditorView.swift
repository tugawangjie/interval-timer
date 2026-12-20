//
//  EditorView.swift
//  IntervalTimer
//
//  Purpose: The routine editor screen: name, warmup, cycle, cooldown, and live total.
//  Owner: T11 Editor feature (plan.md 4.8)
//  Depends on: EditorViewModel, IntervalEditorRow, AccessibilityID
//  Must not import: n/a
//

import IntervalCore
import SwiftUI

/// The editor, presented in a sheet by the library. It owns its navigation stack.
struct EditorView: View {
  @State private var viewModel: EditorViewModel
  @State private var isConfirmingDiscard = false
  /// Called after a successful save or a confirmed discard, so the presenter can dismiss it.
  let onClose: (_ didSave: Bool) -> Void

  /// Creates the editor.
  /// - Parameters:
  ///   - viewModel: The state to edit.
  ///   - onClose: Called with `true` after saving and `false` after discarding or cancelling.
  init(viewModel: EditorViewModel, onClose: @escaping (_ didSave: Bool) -> Void) {
    _viewModel = State(initialValue: viewModel)
    self.onClose = onClose
  }

  var body: some View {
    NavigationStack {
      Form {
        nameSection
        warmupSection
        cycleSection
        cooldownSection
      }
      .environment(\.editMode, .constant(.active))
      .safeAreaInset(edge: .bottom, spacing: 0) { totalBar }
      .navigationTitle(viewModel.isNew ? EditorStrings.newTitle : EditorStrings.editTitle)
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button(EditorStrings.cancel, action: cancel)
            .accessibilityIdentifier(AccessibilityID.editorCancel.identifier)
        }
        ToolbarItem(placement: .confirmationAction) {
          Button(EditorStrings.save, action: save)
            .disabled(!viewModel.canSave)
            .accessibilityIdentifier(AccessibilityID.editorSave.identifier)
        }
      }
      .confirmationDialog(
        EditorStrings.discardTitle, isPresented: $isConfirmingDiscard, titleVisibility: .visible
      ) {
        Button(EditorStrings.discard, role: .destructive) { close(didSave: false) }
          .accessibilityIdentifier(AccessibilityID.editorDiscardConfirm.identifier)
        Button(EditorStrings.keepEditing) {}
          .accessibilityIdentifier(AccessibilityID.editorDiscardCancel.identifier)
      }
      .alert(EditorStrings.saveFailedTitle, isPresented: $viewModel.hasSaveFailed) {
        Button(EditorStrings.ok, role: .cancel) {}
      } message: {
        Text(EditorStrings.saveFailedMessage)
      }
    }
    .interactiveDismissDisabled(viewModel.hasUnsavedChanges)
    .onDisappear { viewModel.endPreviewing() }
  }

  // MARK: Sections

  private var nameSection: some View {
    Section {
      TextField(EditorStrings.namePlaceholder, text: $viewModel.draft.name)
        .foregroundStyle(viewModel.isInvalid(.name) ? Color.red : Color.primary)
        .accessibilityIdentifier(AccessibilityID.editorName.identifier)
      caption(viewModel.message(for: .name), id: .editorNameIssue)
    } header: {
      Text(EditorStrings.nameSection)
    }
  }

  private var warmupSection: some View {
    Section {
      Toggle(EditorStrings.warmupToggle, isOn: $viewModel.hasWarmup)
        .accessibilityIdentifier(AccessibilityID.editorWarmupToggle.identifier)
      if viewModel.draft.warmup != nil {
        fixedRow(
          binding: warmupBinding, slot: .warmup, issueSlot: .warmup,
          name: EditorStrings.warmupSection)
      }
    }
  }

  private var cooldownSection: some View {
    Section {
      Toggle(EditorStrings.cooldownToggle, isOn: $viewModel.hasCooldown)
        .accessibilityIdentifier(AccessibilityID.editorCooldownToggle.identifier)
      if viewModel.draft.cooldown != nil {
        fixedRow(
          binding: cooldownBinding, slot: .cooldown, issueSlot: .cooldown,
          name: EditorStrings.cooldownSection)
      }
    }
  }

  private var cycleSection: some View {
    Section {
      ForEach($viewModel.draft.cycle) { $interval in
        let index = viewModel.draft.cycle.firstIndex { $0.id == interval.id } ?? 0
        let name = EditorStrings.intervalName(index: index)
        IntervalEditorRow(
          interval: $interval, slot: .cycle(index: index), accessibilityName: name,
          issueMessage: viewModel.message(for: .cycle(index: index)),
          isLabelInvalid: viewModel.isInvalid(.interval(.cycle(index: index), .label)),
          isDurationInvalid: viewModel.isInvalid(.interval(.cycle(index: index), .duration)),
          preview: viewModel.previewSound,
          remove: { viewModel.removeInterval(id: interval.id) }
        )
        .accessibilityAction(named: EditorStrings.moveUp) {
          viewModel.moveInterval(id: interval.id, by: -1)
        }
        .accessibilityAction(named: EditorStrings.moveDown) {
          viewModel.moveInterval(id: interval.id, by: 1)
        }
      }
      .onMove(perform: viewModel.moveIntervals)
      Button {
        viewModel.addInterval()
      } label: {
        Label(EditorStrings.addInterval, systemImage: "plus.circle.fill")
      }
      .disabled(!viewModel.canAddInterval)
      .accessibilityIdentifier(AccessibilityID.editorAddInterval.identifier)
      caption(viewModel.message(for: .cycleIntervals(cycle: 0)), id: .editorCycleIssue)
      Stepper(
        value: $viewModel.draft.cycleCount,
        in: Limits.cycleCount.lowerBound...Limits.cycleCount.upperBound
      ) {
        HStack {
          Text(EditorStrings.cycleCount)
          Spacer()
          Text(EditorStrings.cycleCountValue(viewModel.draft.cycleCount))
            .foregroundStyle(viewModel.isInvalid(.cycleCount(cycle: 0)) ? Color.red : Color.secondary)
            .accessibilityIdentifier(AccessibilityID.editorCycleCountValue.identifier)
        }
      }
      .accessibilityValue(EditorStrings.cycleCountValue(viewModel.draft.cycleCount))
      .accessibilityIdentifier(AccessibilityID.editorCycleCountStepper.identifier)
      caption(viewModel.message(for: .cycleCount(cycle: 0)), id: .editorCycleCountIssue)
    } header: {
      Text(EditorStrings.cycleSection)
    }
  }

  /// The live total, pinned so it stays visible while the form scrolls.
  private var totalBar: some View {
    Text(EditorStrings.total(viewModel.formattedTotal))
      .font(.headline)
      .monospacedDigit()
      .frame(maxWidth: .infinity)
      .padding(.vertical, 12)
      .background(.bar)
      .accessibilityIdentifier(AccessibilityID.editorTotal.identifier)
  }

  // MARK: Helpers

  @ViewBuilder
  private func fixedRow(
    binding: Binding<IntervalSpec>, slot: AccessibilityID.Slot, issueSlot: ValidationIssue.Slot,
    name: String
  ) -> some View {
    IntervalEditorRow(
      interval: binding, slot: slot, accessibilityName: name,
      issueMessage: viewModel.message(for: issueSlot),
      isLabelInvalid: viewModel.isInvalid(.interval(issueSlot, .label)),
      isDurationInvalid: viewModel.isInvalid(.interval(issueSlot, .duration)),
      preview: viewModel.previewSound, remove: nil)
  }

  @ViewBuilder
  private func caption(_ message: String?, id: AccessibilityID) -> some View {
    if let message {
      Text(message)
        .font(.caption)
        .foregroundStyle(.red)
        .accessibilityIdentifier(id.identifier)
    }
  }

  private var warmupBinding: Binding<IntervalSpec> {
    Binding(
      get: { viewModel.draft.warmup ?? IntervalSpec(label: "", duration: 0, cue: .speak) },
      set: { viewModel.draft.warmup = $0 })
  }

  private var cooldownBinding: Binding<IntervalSpec> {
    Binding(
      get: { viewModel.draft.cooldown ?? IntervalSpec(label: "", duration: 0, cue: .speak) },
      set: { viewModel.draft.cooldown = $0 })
  }

  private func cancel() {
    if viewModel.hasUnsavedChanges {
      isConfirmingDiscard = true
    } else {
      close(didSave: false)
    }
  }

  private func save() {
    if viewModel.save() { close(didSave: true) }
  }

  private func close(didSave: Bool) {
    onClose(didSave)
  }
}
