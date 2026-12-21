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
  var saveButton: XCUIElement {
    // The toolbar wraps the button in a same-named container whose enabled state never changes.
    app.buttons.matching(identifier: AccessibilityID.editorSave.identifier).firstMatch
  }
  /// The live total duration text.
  var total: XCUIElement { find(.editorTotal) }

  /// Replaces the routine name.
  func setName(_ name: String) { replaceText(of: nameField, with: name) }

  /// Turns the warmup toggle to the given state.
  func setWarmup(enabled: Bool) { setToggle(reveal(.editorWarmupToggle), to: enabled) }

  /// Turns the cooldown toggle to the given state.
  func setCooldown(enabled: Bool) { setToggle(reveal(.editorCooldownToggle), to: enabled) }

  /// Sets an interval's label.
  func setLabel(_ label: String, for slot: AccessibilityID.Slot) {
    replaceText(of: reveal(.editorInterval(slot, .label)), with: label)
  }

  /// Sets an interval's duration through its minutes and seconds wheels.
  func setDuration(minutes: Int, seconds: Int, for slot: AccessibilityID.Slot) {
    adjust(wheel(.editorInterval(slot, .minutes)), to: minutes)
    adjust(wheel(.editorInterval(slot, .seconds)), to: seconds)
  }

  /// Adds an interval to a cycle.
  func tapAddInterval(cycle: Int = 0) { reveal(.editorCycle(cycle, .add)).tap() }

  /// Adds a cycle.
  func tapAddCycle() { reveal(.editorAddCycle).tap() }

  /// Sets a cycle's optional name.
  func setCycleName(_ name: String, cycle: Int) {
    replaceText(of: reveal(.editorCycle(cycle, .name)), with: name)
  }

  /// The derived caption of a cycle, for example `Repeats 5 times, 1:00 each, 5:00 total`.
  func summary(cycle: Int) -> XCUIElement { reveal(.editorCycle(cycle, .summary)) }

  /// The cycle's repeat stepper.
  func repeatStepper(cycle: Int) -> XCUIElement { reveal(.editorCycle(cycle, .repeatStepper)) }

  /// Opens a cycle's overflow menu and taps one of its items.
  func chooseFromCycleMenu(cycle: Int, _ item: AccessibilityID.CycleControl) {
    reveal(.editorCycle(cycle, .menu)).tap()
    let button = app.buttons.matching(
      identifier: AccessibilityID.editorCycle(cycle, item).identifier
    ).firstMatch
    _ = button.waitForExistence(timeout: 5)
    button.tap()
  }

  /// Confirms the delete-cycle dialog.
  func confirmCycleDelete() { find(.editorCycleDeleteConfirm).tap() }

  /// Removes the cycle interval at an index.
  func removeInterval(_ index: Int) {
    reveal(.editorInterval(.cycle(index: index), .remove)).tap()
  }

  /// Taps a cycle's repeat stepper increment button.
  func incrementRepeat(cycle: Int = 0) {
    repeatStepper(cycle: cycle).buttons.element(boundBy: 1).tap()
  }

  /// The text of the validation caption under an interval, if shown.
  func issue(for slot: AccessibilityID.Slot) -> XCUIElement {
    find(.editorInterval(slot, .issue))
  }

  /// Opens the cue picker for an interval.
  func openCuePicker(for slot: AccessibilityID.Slot) {
    reveal(.editorInterval(slot, .cue)).tap()
  }

  /// Picks a bundled sound in the cue picker.
  func chooseSound(_ rawValue: String) { find(.cuePickerSound(rawValue)).tap() }

  /// Waits until the Save button is enabled or disabled, returning whether it got there.
  func waitForSave(enabled: Bool, timeout: TimeInterval = 5) -> Bool {
    let predicate = NSPredicate(format: "isEnabled == %@", NSNumber(value: enabled))
    let expectation = XCTNSPredicateExpectation(predicate: predicate, object: saveButton)
    return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
  }

  /// Taps Save and waits for the editor to close.
  ///
  /// A tap that lands while the form is still settling is dropped, so it is repeated.
  func tapSave() {
    for _ in 0..<3 {
      saveButton.tap()
      let closed = XCTNSPredicateExpectation(
        predicate: NSPredicate(format: "exists == false"), object: nameField)
      if XCTWaiter().wait(for: [closed], timeout: 5) == .completed { return }
    }
  }

  /// Dismisses the keyboard with its Return key, so rows below it become hittable.
  func dismissKeyboard() {
    let key = app.keyboards.buttons.matching(identifier: "Return").firstMatch
    if key.exists { key.tap() }
  }

  /// Taps Cancel.
  func tapCancel() { find(.editorCancel).tap() }

  /// Confirms discarding changes.
  func confirmDiscard() { find(.editorDiscardConfirm).tap() }

  /// The wheel inside a picker; SwiftUI puts the identifier on the picker container.
  private func wheel(_ id: AccessibilityID) -> XCUIElement {
    let element = reveal(id)
    return element.elementType == .pickerWheel ? element : element.pickerWheels.firstMatch
  }

  /// Moves a wheel to a value, skipping the slow adjustment when it already shows it.
  private func adjust(_ wheel: XCUIElement, to value: Int) {
    if wheel.value as? String == String(value) { return }
    wheel.adjust(toPickerWheelValue: String(value))
  }

  private func setToggle(_ toggle: XCUIElement, to enabled: Bool) {
    // A tap that lands while the form is still animating is dropped, so tap until it sticks.
    let predicate = NSPredicate(format: "value == %@", enabled ? "1" : "0")
    for _ in 0..<3 {
      if toggle.value as? String == (enabled ? "1" : "0") { return }
      // The row is the element; only the switch at its trailing edge toggles it.
      toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
      let expectation = XCTNSPredicateExpectation(predicate: predicate, object: toggle)
      if XCTWaiter().wait(for: [expectation], timeout: 2) == .completed { return }
    }
  }

  /// Replaces the text of a field.
  func replaceText(of field: XCUIElement, with text: String) {
    clearText(of: field)
    field.typeText(text)
  }

  /// Empties a field, leaving it focused.
  func clearText(of field: XCUIElement) {
    focus(field)
    if let current = field.value as? String, !current.isEmpty {
      field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
    }
  }

  /// Taps a field until it has keyboard focus.
  ///
  /// Typing before focus arrives fails with "no keyboard focus", so the tap is repeated.
  private func focus(_ field: XCUIElement) {
    let focused = NSPredicate(format: "hasKeyboardFocus == true")
    for _ in 0..<3 {
      field.tap()
      let expectation = XCTNSPredicateExpectation(predicate: focused, object: field)
      if XCTWaiter().wait(for: [expectation], timeout: 3) == .completed { return }
    }
  }

  /// The element with this identifier, of any type, without scrolling to it.
  func find(_ id: AccessibilityID) -> XCUIElement {
    app.descendants(matching: .any).matching(identifier: id.identifier).firstMatch
  }

  /// The element with this identifier after scrolling the form until it is on screen.
  ///
  /// The form is lazy, so rows far from the viewport do not exist until scrolled near.
  /// Drags start at the right edge so they never land on a picker wheel.
  func reveal(_ id: AccessibilityID) -> XCUIElement {
    let element = find(id)
    let top: CGFloat = 140  // Below the navigation bar.
    let keyboard = app.keyboards.firstMatch
    // Above the pinned total bar, and above the keyboard when it is up.
    var bottom = app.frame.height - 130
    var attempts = 0
    // Scrolling up only starts after 12 misses, so the budget covers a long way back to the top.
    while attempts < 45 {
      let isKeyboardUp = keyboard.exists
      bottom = isKeyboardUp ? keyboard.frame.minY - 60 : app.frame.height - 130
      if element.exists && element.isHittable {
        let frame = element.frame
        if frame.minY >= top && frame.maxY <= bottom { break }
      }
      let isAbove = element.exists && element.frame.minY < top
      let scrollingUp = isAbove || (!element.exists && attempts >= 12)
      // With the keyboard up, the lower part of the screen is not the form, so drag higher.
      let low: CGFloat = isKeyboardUp ? 0.5 : 0.7
      let high: CGFloat = isKeyboardUp ? 0.25 : 0.35
      let from = CGVector(dx: 0.99, dy: scrollingUp ? high : low)
      let to = CGVector(dx: 0.99, dy: scrollingUp ? low : high)
      app.coordinate(withNormalizedOffset: from).press(
        forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: to))
      attempts += 1
    }
    return element
  }
}
