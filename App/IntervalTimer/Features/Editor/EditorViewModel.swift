//
//  EditorViewModel.swift
//  IntervalTimer
//
//  Purpose: Holds the draft routine being edited and derives validation, total, and save state.
//  Owner: T11 Editor feature (plan.md 4.8)
//  Depends on: RoutineSpec, Validation, RoutineStoring, CuePlaying
//  Must not import: SwiftUI
//

import Foundation
import IntervalCore
import Observation

/// The state and actions behind the routine editor.
///
/// The view edits ``draft`` directly; everything else is derived from it, so there is no second
/// copy of the data to keep in sync. Spec: Routine editor (configure stage).
@MainActor
@Observable
public final class EditorViewModel {
  /// The routine being edited. Interval ids stay stable across edits and reorders.
  public var draft: RoutineSpec

  /// The routine as it was when the editor opened, used to detect unsaved changes.
  public let original: RoutineSpec

  /// Whether the editor was opened to create a routine rather than edit a saved one.
  public let isNew: Bool

  /// The sound being previewed most recently, for highlighting in the picker.
  public private(set) var lastPreviewedSound: SoundID?

  /// Whether the last save attempt failed.
  public var hasSaveFailed = false

  @ObservationIgnored private let store: any RoutineStoring
  @ObservationIgnored private let cuePlayer: any CuePlaying
  @ObservationIgnored private var isPreviewPrepared = false

  /// Creates a view model.
  /// - Parameters:
  ///   - routine: The saved routine to edit, or `nil` to start a new one with defaults.
  ///   - store: Where ``save()`` writes.
  ///   - cuePlayer: Plays sound previews.
  public init(routine: RoutineSpec? = nil, store: any RoutineStoring, cuePlayer: any CuePlaying) {
    let start = routine ?? Self.newRoutine()
    self.draft = start
    self.original = start
    self.isNew = routine == nil
    self.store = store
    self.cuePlayer = cuePlayer
  }

  /// A new routine: one cycle with one interval, repeat count 1, no warmup or cooldown.
  public static func newRoutine() -> RoutineSpec {
    RoutineSpec(
      name: EditorStrings.newTitle,
      cycles: [
        CycleSpec(
          intervals: [IntervalSpec(label: "Work", duration: 30, cue: .sound(.bell))],
          repeatCount: 1)
      ])
  }

  // MARK: Derived state

  /// Every validation problem of the draft, in editor order.
  public var issues: [ValidationIssue] { Validation.issues(for: draft) }

  /// Whether Save is allowed: the draft has no issues.
  public var canSave: Bool { issues.isEmpty }

  /// The live total running time of the draft in seconds.
  public var totalDuration: Int { draft.totalDuration }

  /// The live total formatted as a clock string.
  public var formattedTotal: String { DurationFormatter.string(from: totalDuration) }

  /// Whether the draft differs from what was opened.
  public var hasUnsavedChanges: Bool { draft != original }

  /// Whether another cycle may be added.
  public var canAddCycle: Bool { draft.cycles.count < Limits.cyclesPerRoutine.upperBound }

  /// Whether a cycle may be deleted. A routine always keeps at least one cycle.
  public var canDeleteCycle: Bool { draft.cycles.count > Limits.cyclesPerRoutine.lowerBound }

  /// Whether another interval may be added to the cycle at this position.
  public func canAddInterval(toCycle cycle: Int) -> Bool {
    guard draft.cycles.indices.contains(cycle) else { return false }
    return draft.cycles[cycle].intervals.count < Limits.intervalsPerCycle.upperBound
  }

  /// The reasons a field is invalid, empty when it is valid.
  public func reasons(for field: ValidationIssue.Field) -> [ValidationIssue.Reason] {
    issues.filter { $0.field == field }.map(\.reason)
  }

  /// The caption for a routine-level field, or `nil` when it is valid.
  public func message(for field: ValidationIssue.Field) -> String? {
    reasons(for: field).first.map { EditorStrings.message(for: $0, field: field) }
  }

  /// The caption for an interval, covering its label and duration, or `nil` when it is valid.
  public func message(for slot: ValidationIssue.Slot) -> String? {
    let messages = [ValidationIssue.IntervalField.label, .duration].compactMap {
      message(for: .interval(slot, $0))
    }
    return messages.isEmpty ? nil : messages.joined(separator: " ")
  }

  /// Whether a field is invalid, for highlighting.
  public func isInvalid(_ field: ValidationIssue.Field) -> Bool {
    !reasons(for: field).isEmpty
  }

  // MARK: Warmup and cooldown

  /// Whether the routine has a warmup.
  public var hasWarmup: Bool {
    get { draft.warmup != nil }
    set {
      draft.warmup = newValue ? (draft.warmup ?? makeInterval(label: "Warmup", seconds: 60)) : nil
    }
  }

  /// Whether the routine has a cooldown.
  public var hasCooldown: Bool {
    get { draft.cooldown != nil }
    set {
      draft.cooldown =
        newValue ? (draft.cooldown ?? makeInterval(label: "Cooldown", seconds: 60)) : nil
    }
  }

  // MARK: Cycles

  /// Appends a cycle with one interval that copies the previous cycle's last interval cue.
  ///
  /// The new cycle repeats once and is unnamed. Does nothing at the cycle limit.
  public func addCycle() {
    guard canAddCycle else { return }
    let cue = draft.cycles.last?.intervals.last?.cue ?? .sound(.bell)
    draft.cycles.append(
      CycleSpec(
        intervals: [IntervalSpec(label: "Interval", duration: 30, cue: cue)], repeatCount: 1))
  }

  /// Removes the cycle with this id. Does nothing when it is the only cycle.
  public func removeCycle(id: UUID) {
    guard canDeleteCycle else { return }
    draft.cycles.removeAll { $0.id == id }
  }

  /// Inserts a copy of the cycle right after it, with new ids for the cycle and its intervals.
  ///
  /// Does nothing at the cycle limit.
  public func duplicateCycle(id: UUID) {
    guard canAddCycle, let index = draft.cycles.firstIndex(where: { $0.id == id }) else { return }
    var copy = draft.cycles[index]
    copy.id = UUID()
    copy.intervals = copy.intervals.map { interval in
      var duplicate = interval
      duplicate.id = UUID()
      return duplicate
    }
    draft.cycles.insert(copy, at: index + 1)
  }

  /// Moves one cycle by a number of positions, clamped to the list. Ids are unchanged.
  public func moveCycle(id: UUID, by offset: Int) {
    guard let index = draft.cycles.firstIndex(where: { $0.id == id }) else { return }
    let target = max(0, min(index + offset, draft.cycles.count - 1))
    guard target != index else { return }
    draft.cycles.move(
      fromOffsets: IndexSet(integer: index), toOffset: target > index ? target + 1 : target)
  }

  /// The cycle's display title: its trimmed name, or a positional title such as `Cycle 2`.
  public func title(ofCycle cycle: Int) -> String {
    guard draft.cycles.indices.contains(cycle) else {
      return EditorStrings.cycleTitle(index: cycle)
    }
    let name = draft.cycles[cycle].name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    return name.isEmpty ? EditorStrings.cycleTitle(index: cycle) : name
  }

  /// The derived time caption of a cycle, for example `Repeats 5 times, 1:00 each, 5:00 total`.
  public func summary(ofCycle cycle: Int) -> String {
    guard draft.cycles.indices.contains(cycle) else { return "" }
    let spec = draft.cycles[cycle]
    return EditorStrings.cycleSummary(
      repeatCount: spec.repeatCount,
      round: DurationFormatter.string(from: spec.roundDuration),
      total: DurationFormatter.string(from: spec.duration))
  }

  // MARK: Cycle intervals

  /// Appends an interval to a cycle, copying the previous interval's cue.
  ///
  /// Does nothing at the interval limit or for an unknown cycle.
  public func addInterval(toCycle cycle: Int) {
    guard canAddInterval(toCycle: cycle) else { return }
    let cue = draft.cycles[cycle].intervals.last?.cue ?? .sound(.bell)
    draft.cycles[cycle].intervals.append(IntervalSpec(label: "Interval", duration: 30, cue: cue))
  }

  /// Removes the interval with this id from whichever cycle holds it. Other ids are unchanged.
  public func removeInterval(id: UUID) {
    for index in draft.cycles.indices {
      draft.cycles[index].intervals.removeAll { $0.id == id }
    }
  }

  /// Moves intervals of one cycle the way `onMove` reports them. Ids are unchanged.
  public func moveIntervals(inCycle cycle: Int, from source: IndexSet, to destination: Int) {
    guard draft.cycles.indices.contains(cycle) else { return }
    var intervals = draft.cycles[cycle].intervals
    var moving: [IntervalSpec] = []
    for index in source.sorted() where intervals.indices.contains(index) {
      moving.append(intervals[index])
    }
    let insertion = destination - source.filter { $0 < destination }.count
    intervals.remove(atOffsets: source)
    intervals.insert(contentsOf: moving, at: max(0, min(insertion, intervals.count)))
    draft.cycles[cycle].intervals = intervals
  }

  /// Moves one interval by a number of positions within its cycle, clamped, for VoiceOver actions.
  public func moveInterval(id: UUID, by offset: Int) {
    for cycle in draft.cycles.indices {
      guard let index = draft.cycles[cycle].intervals.firstIndex(where: { $0.id == id }) else {
        continue
      }
      let target = max(0, min(index + offset, draft.cycles[cycle].intervals.count - 1))
      guard target != index else { return }
      draft.cycles[cycle].intervals.move(
        fromOffsets: IndexSet(integer: index), toOffset: target > index ? target + 1 : target)
      return
    }
  }

  // MARK: Cues

  /// Plays a sound through the cue player so the user can hear it.
  public func previewSound(_ sound: SoundID) {
    if !isPreviewPrepared {
      try? cuePlayer.prepare()
      isPreviewPrepared = true
    }
    lastPreviewedSound = sound
    cuePlayer.play(.sound(sound), label: "")
  }

  /// Releases the audio session after previewing. Safe to call when nothing was previewed.
  public func endPreviewing() {
    guard isPreviewPrepared else { return }
    cuePlayer.teardown()
    isPreviewPrepared = false
  }

  // MARK: Saving

  /// Saves the draft when it is valid.
  /// - Returns: `true` when the routine was written; `false` when it is invalid or the store failed,
  ///   in which case ``hasSaveFailed`` is set for store failures.
  @discardableResult
  public func save() -> Bool {
    guard canSave else { return false }
    do {
      try store.save(Self.trimmed(draft))
      hasSaveFailed = false
      return true
    } catch {
      hasSaveFailed = true
      return false
    }
  }

  /// Returns the routine with surrounding whitespace removed from its name and labels.
  ///
  /// Validation measures trimmed text, so saving the trimmed text keeps stored values within
  /// the limits and makes speech and the run screen show what the user meant.
  private static func trimmed(_ routine: RoutineSpec) -> RoutineSpec {
    func trim(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    func trim(_ interval: IntervalSpec) -> IntervalSpec {
      var result = interval
      result.label = trim(interval.label)
      return result
    }
    var result = routine
    result.name = trim(routine.name)
    result.warmup = routine.warmup.map(trim)
    result.cycles = routine.cycles.map { cycle in
      var copy = cycle
      let name = cycle.name.map(trim)
      copy.name = (name?.isEmpty ?? true) ? nil : name
      copy.intervals = cycle.intervals.map(trim)
      return copy
    }
    result.cooldown = routine.cooldown.map(trim)
    return result
  }

  private func makeInterval(label: String, seconds: Int) -> IntervalSpec {
    IntervalSpec(
      label: label, duration: seconds,
      cue: draft.cycles.first?.intervals.first?.cue ?? .sound(.bell))
  }
}
