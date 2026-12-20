//
//  EditorView.swift
//  IntervalTimer
//
//  Purpose: The routine editor screen: name, warmup, cycles, cooldown, and live total.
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
  /// The id of the cycle awaiting delete confirmation, if any.
  @State private var cycleToDelete: UUID?
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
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
        cycleSections
        addCycleSection
        cooldownSection
      }
      .environment(\.editMode, .constant(.active))
      .scrollDismissesKeyboard(.interactively)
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
      .confirmationDialog(
        deleteTitle, isPresented: isConfirmingCycleDelete, titleVisibility: .visible
      ) {
        Button(EditorStrings.deleteCycleConfirm, role: .destructive) {
          if let id = cycleToDelete { viewModel.removeCycle(id: id) }
          cycleToDelete = nil
        }
        .accessibilityIdentifier(AccessibilityID.editorCycleDeleteConfirm.identifier)
        Button(EditorStrings.keepEditing, role: .cancel) { cycleToDelete = nil }
          .accessibilityIdentifier(AccessibilityID.editorCycleDeleteCancel.identifier)
      } message: {
        Text(EditorStrings.deleteCycleMessage)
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

  private var cycleSections: some View {
    ForEach($viewModel.draft.cycles) { $cycle in
      let cycleIndex = viewModel.draft.cycles.firstIndex { $0.id == cycle.id } ?? 0
      Section {
        cycleBody(cycle: $cycle, cycleIndex: cycleIndex)
      } header: {
        cycleHeader(cycleIndex: cycleIndex, id: cycle.id)
      }
    }
  }

  @ViewBuilder
  private func cycleBody(cycle: Binding<CycleSpec>, cycleIndex: Int) -> some View {
    TextField(EditorStrings.cycleNamePlaceholder, text: optionalName(cycle.name))
      .foregroundStyle(
        viewModel.isInvalid(.cycleName(cycle: cycleIndex)) ? Color.red : Color.primary
      )
      .accessibilityIdentifier(AccessibilityID.editorCycle(cycleIndex, .name).identifier)
    caption(
      viewModel.message(for: .cycleName(cycle: cycleIndex)),
      id: .editorCycle(cycleIndex, .nameIssue))
    ForEach(cycle.intervals) { $interval in
      let index = cycle.wrappedValue.intervals.firstIndex { $0.id == interval.id } ?? 0
      let slot = ValidationIssue.Slot.cycle(cycle: cycleIndex, index: index)
      IntervalEditorRow(
        interval: $interval, slot: .cycle(cycle: cycleIndex, index: index),
        accessibilityName: EditorStrings.intervalName(
          cycle: cycleIndex, index: index, isOnlyCycle: viewModel.draft.cycles.count == 1),
        issueMessage: viewModel.message(for: slot),
        isLabelInvalid: viewModel.isInvalid(.interval(slot, .label)),
        isDurationInvalid: viewModel.isInvalid(.interval(slot, .duration)),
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
    .onMove { source, destination in
      viewModel.moveIntervals(inCycle: cycleIndex, from: source, to: destination)
    }
    Button {
      viewModel.addInterval(toCycle: cycleIndex)
    } label: {
      Label(EditorStrings.addInterval, systemImage: "plus.circle.fill")
    }
    .disabled(!viewModel.canAddInterval(toCycle: cycleIndex))
    .accessibilityIdentifier(AccessibilityID.editorCycle(cycleIndex, .add).identifier)
    caption(
      viewModel.message(for: .cycleIntervals(cycle: cycleIndex)),
      id: .editorCycle(cycleIndex, .issue))
    repeatRow(cycle: cycle, cycleIndex: cycleIndex)
    caption(
      viewModel.message(for: .cycleCount(cycle: cycleIndex)),
      id: .editorCycle(cycleIndex, .repeatIssue))
    Text(viewModel.summary(ofCycle: cycleIndex))
      .font(.callout)
      .foregroundStyle(.secondary)
      .monospacedDigit()
      .accessibilityIdentifier(AccessibilityID.editorCycle(cycleIndex, .summary).identifier)
  }

  /// The repeat stepper. At accessibility text sizes the label gets its own full-width line,
  /// because beside the stepper it would break mid-word.
  @ViewBuilder
  private func repeatRow(cycle: Binding<CycleSpec>, cycleIndex: Int) -> some View {
    let count = cycle.wrappedValue.repeatCount
    let isInvalid = viewModel.isInvalid(.cycleCount(cycle: cycleIndex))
    let range = Limits.repeatCount.lowerBound...Limits.repeatCount.upperBound
    let valueID = AccessibilityID.editorCycle(cycleIndex, .repeatValue).identifier
    let stepperID = AccessibilityID.editorCycle(cycleIndex, .repeatStepper).identifier
    if dynamicTypeSize.isAccessibilitySize {
      VStack(alignment: .leading, spacing: 8) {
        (Text(EditorStrings.cycleCount) + Text("  ") + Text(EditorStrings.cycleCountValue(count)))
          .foregroundStyle(isInvalid ? Color.red : Color.primary)
          .accessibilityHidden(true)
        Stepper(EditorStrings.cycleCount, value: cycle.repeatCount, in: range)
          .labelsHidden()
          .accessibilityLabel(EditorStrings.cycleCount)
          .accessibilityValue(EditorStrings.cycleCountValue(count))
          .accessibilityIdentifier(stepperID)
      }
    } else {
      Stepper(value: cycle.repeatCount, in: range) {
        HStack {
          Text(EditorStrings.cycleCount)
          Spacer()
          Text(EditorStrings.cycleCountValue(count))
            .foregroundStyle(isInvalid ? Color.red : Color.secondary)
            .accessibilityIdentifier(valueID)
        }
      }
      .accessibilityValue(EditorStrings.cycleCountValue(count))
      .accessibilityIdentifier(stepperID)
    }
  }

  private func cycleHeader(cycleIndex: Int, id: UUID) -> some View {
    HStack {
      Text(viewModel.title(ofCycle: cycleIndex))
        .textCase(nil)
      Spacer()
      Menu {
        Button {
          viewModel.duplicateCycle(id: id)
        } label: {
          Label(EditorStrings.duplicateCycle, systemImage: "plus.square.on.square")
        }
        .disabled(!viewModel.canAddCycle)
        .accessibilityIdentifier(AccessibilityID.editorCycle(cycleIndex, .duplicate).identifier)
        Button {
          viewModel.moveCycle(id: id, by: -1)
        } label: {
          Label(EditorStrings.moveCycleUp, systemImage: "arrow.up")
        }
        .disabled(cycleIndex == 0)
        .accessibilityIdentifier(AccessibilityID.editorCycle(cycleIndex, .moveUp).identifier)
        Button {
          viewModel.moveCycle(id: id, by: 1)
        } label: {
          Label(EditorStrings.moveCycleDown, systemImage: "arrow.down")
        }
        .disabled(cycleIndex == viewModel.draft.cycles.count - 1)
        .accessibilityIdentifier(AccessibilityID.editorCycle(cycleIndex, .moveDown).identifier)
        Button(role: .destructive) {
          requestDeleteCycle(id: id)
        } label: {
          Label(EditorStrings.deleteCycle, systemImage: "trash")
        }
        .disabled(!viewModel.canDeleteCycle)
        .accessibilityIdentifier(AccessibilityID.editorCycle(cycleIndex, .delete).identifier)
      } label: {
        Image(systemName: "ellipsis.circle")
          .accessibilityLabel(
            "\(EditorStrings.cycleActions), \(viewModel.title(ofCycle: cycleIndex))")
      }
      .accessibilityIdentifier(AccessibilityID.editorCycle(cycleIndex, .menu).identifier)
    }
  }

  private var addCycleSection: some View {
    Section {
      Button {
        viewModel.addCycle()
      } label: {
        Label(EditorStrings.addCycle, systemImage: "plus.circle.fill")
      }
      .disabled(!viewModel.canAddCycle)
      .accessibilityIdentifier(AccessibilityID.editorAddCycle.identifier)
      caption(viewModel.message(for: .cycles), id: .editorCyclesIssue)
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

  /// A binding that shows an unnamed cycle as empty text and stores empty text as `nil`.
  private func optionalName(_ name: Binding<String?>) -> Binding<String> {
    Binding(
      get: { name.wrappedValue ?? "" },
      set: { name.wrappedValue = $0.isEmpty ? nil : $0 })
  }

  private var deleteTitle: String {
    guard let id = cycleToDelete,
      let index = viewModel.draft.cycles.firstIndex(where: { $0.id == id })
    else { return "" }
    return EditorStrings.deleteCycleTitle(viewModel.title(ofCycle: index))
  }

  private var isConfirmingCycleDelete: Binding<Bool> {
    Binding(get: { cycleToDelete != nil }, set: { if !$0 { cycleToDelete = nil } })
  }

  /// Deletes an empty cycle at once and asks first when it holds intervals.
  private func requestDeleteCycle(id: UUID) {
    guard let cycle = viewModel.draft.cycles.first(where: { $0.id == id }) else { return }
    if cycle.intervals.isEmpty {
      viewModel.removeCycle(id: id)
    } else {
      cycleToDelete = id
    }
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
