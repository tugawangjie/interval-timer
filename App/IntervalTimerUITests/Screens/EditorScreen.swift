//
//  EditorScreen.swift
//  IntervalTimerUITests
//
//  Purpose: Page object for the routine editor and cue picker.
//  Owner: T09 UI test infrastructure
//  Depends on: AccessibilityID
//  Must not import: n/a
//

import XCTest

/// Page object for the editor screen, built only on ``AccessibilityID``.
@MainActor
struct EditorScreen {
  let app: XCUIApplication

  /// The routine name field.
  var nameField: XCUIElement { find(.editorName) }
  /// The Save button.
  var saveButton: XCUIElement { find(.editorSave) }
  /// The live total duration text.
  var total: XCUIElement { find(.editorTotal) }

  /// Replaces the routine name.
  func setName(_ name: String) { replaceText(of: nameField, with: name) }

  /// Turns the warmup toggle to the given state.
  func setWarmup(enabled: Bool) { setToggle(find(.editorWarmupToggle), to: enabled) }

  /// Turns the cooldown toggle to the given state.
  func setCooldown(enabled: Bool) { setToggle(find(.editorCooldownToggle), to: enabled) }

  /// Sets an interval's label.
  func setLabel(_ label: String, for slot: AccessibilityID.Slot) {
    replaceText(of: find(.editorInterval(slot, .label)), with: label)
  }

  /// Sets an interval's duration through its minutes and seconds wheels.
  func setDuration(minutes: Int, seconds: Int, for slot: AccessibilityID.Slot) {
    find(.editorInterval(slot, .minutes)).adjust(toPickerWheelValue: String(minutes))
    find(.editorInterval(slot, .seconds)).adjust(toPickerWheelValue: String(seconds))
  }

  /// Adds a cycle interval.
  func tapAddInterval() { find(.editorAddInterval).tap() }

  /// Removes the cycle interval at an index.
  func removeInterval(_ index: Int) {
    find(.editorInterval(.cycle(index: index), .remove)).tap()
  }

  /// Taps the cycle count stepper's increment button.
  func incrementCycleCount() {
    find(.editorCycleCountStepper).buttons.element(boundBy: 1).tap()
  }

  /// The text of the validation caption under an interval, if shown.
  func issue(for slot: AccessibilityID.Slot) -> XCUIElement {
    find(.editorInterval(slot, .issue))
  }

  /// Opens the cue picker for an interval.
  func openCuePicker(for slot: AccessibilityID.Slot) {
    find(.editorInterval(slot, .cue)).tap()
  }

  /// Picks a bundled sound in the cue picker.
  func chooseSound(_ rawValue: String) { find(.cuePickerSound(rawValue)).tap() }

  /// Taps Save.
  func tapSave() { saveButton.tap() }

  /// Taps Cancel.
  func tapCancel() { find(.editorCancel).tap() }

  /// Confirms discarding changes.
  func confirmDiscard() { find(.editorDiscardConfirm).tap() }

  private func setToggle(_ toggle: XCUIElement, to enabled: Bool) {
    if (toggle.value as? String == "1") != enabled { toggle.tap() }
  }

  private func replaceText(of field: XCUIElement, with text: String) {
    field.tap()
    if let current = field.value as? String, !current.isEmpty {
      field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
    }
    field.typeText(text)
  }

  private func find(_ id: AccessibilityID) -> XCUIElement {
    app.descendants(matching: .any).matching(identifier: id.identifier).firstMatch
  }
}
