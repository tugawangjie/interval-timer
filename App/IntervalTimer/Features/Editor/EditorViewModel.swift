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

  /// A new routine: one interval, cycle count 1, no warmup or cooldown.
  public static func newRoutine() -> RoutineSpec {
    RoutineSpec(
      name: EditorStrings.newTitle,
      cycle: [IntervalSpec(label: "Work", duration: 30, cue: .sound(.bell))],
      cycleCount: 1)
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

  /// Whether another cycle interval may be added.
  public var canAddInterval: Bool { draft.cycle.count < Limits.intervalsPerCycle.upperBound }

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

  // MARK: Cycle intervals

  /// Appends a cycle interval that copies the previous interval's cue.
  ///
  /// Does nothing at the interval limit.
  public func addInterval() {
    guard canAddInterval else { return }
    draft.cycle.append(
      IntervalSpec(label: "Interval", duration: 30, cue: draft.cycle.last?.cue ?? .sound(.bell)))
  }

  /// Removes the cycle interval with this id. Other intervals keep their ids.
  public func removeInterval(id: UUID) {
    draft.cycle.removeAll { $0.id == id }
  }

  /// Moves cycle intervals the way `onMove` reports them. Ids are unchanged.
  public func moveIntervals(from source: IndexSet, to destination: Int) {
    var moving: [IntervalSpec] = []
    for index in source.sorted() where draft.cycle.indices.contains(index) {
      moving.append(draft.cycle[index])
    }
    let insertion = destination - source.filter { $0 < destination }.count
    draft.cycle.remove(atOffsets: source)
    draft.cycle.insert(contentsOf: moving, at: max(0, min(insertion, draft.cycle.count)))
  }

  /// Moves one cycle interval by a number of positions, clamped to the list, for VoiceOver actions.
  public func moveInterval(id: UUID, by offset: Int) {
    guard let index = draft.cycle.firstIndex(where: { $0.id == id }) else { return }
    let target = max(0, min(index + offset, draft.cycle.count - 1))
    guard target != index else { return }
    draft.cycle.move(
      fromOffsets: IndexSet(integer: index), toOffset: target > index ? target + 1 : target)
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
    result.cycle = routine.cycle.map(trim)
    result.cooldown = routine.cooldown.map(trim)
    return result
  }

  private func makeInterval(label: String, seconds: Int) -> IntervalSpec {
    IntervalSpec(label: label, duration: seconds, cue: draft.cycle.first?.cue ?? .sound(.bell))
  }
}
