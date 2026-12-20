//
//  EditorViewModelTests.swift
//  IntervalTimerTests
//
//  Purpose: Verifies the editor view model's defaults, validation mapping, totals, and saving.
//  Owner: T11 Editor feature
//  Depends on: EditorViewModel, RecordingCuePlayer
//  Must not import: n/a
//

import Foundation
import IntervalCore
import Testing

@testable import IntervalTimer

@MainActor
private final class EditorRecordingStore: RoutineStoring {
  var saved: [RoutineSpec] = []
  var shouldFail = false

  func all() throws -> [RoutineSpec] { saved }
  func save(_ routine: RoutineSpec) throws {
    if shouldFail { throw RoutineStoreError.notFound(routine.id) }
    saved.append(routine)
  }
  func duplicate(id: UUID) throws -> RoutineSpec { throw RoutineStoreError.notFound(id) }
  func delete(id: UUID) throws {}
}

@MainActor
private func makeViewModel(
  routine: RoutineSpec? = nil, store: EditorRecordingStore = EditorRecordingStore(),
  player: RecordingCuePlayer = RecordingCuePlayer()
) -> EditorViewModel {
  EditorViewModel(routine: routine, store: store, cuePlayer: player)
}

@MainActor
@Suite("EditorViewModel")
struct EditorViewModelTests {
  @Test("New routine has one interval, cycle count 1, and no warmup or cooldown")
  func newRoutineDefaults() {
    let viewModel = makeViewModel()

    #expect(viewModel.isNew)
    #expect(viewModel.draft.cycles.count == 1)
    #expect(viewModel.draft.cycles[0].intervals.count == 1)
    #expect(viewModel.draft.cycles[0].repeatCount == 1)
    #expect(viewModel.draft.warmup == nil)
    #expect(viewModel.draft.cooldown == nil)
    #expect(viewModel.canSave)
    #expect(!viewModel.hasUnsavedChanges)
  }

  @Test("A new interval copies the previous interval's cue")
  func newIntervalCopiesCue() {
    let viewModel = makeViewModel()
    viewModel.draft.cycles[0].intervals[0].cue = .speak

    viewModel.addInterval(toCycle: 0)
    viewModel.draft.cycles[0].intervals[1].cue = .sound(.gong)
    viewModel.addInterval(toCycle: 0)

    #expect(viewModel.draft.cycles[0].intervals[2].cue == .sound(.gong))
  }

  @Test("Adding stops at the interval limit")
  func addStopsAtLimit() {
    let viewModel = makeViewModel()

    for _ in 0..<30 { viewModel.addInterval(toCycle: 0) }

    #expect(viewModel.draft.cycles[0].intervals.count == Limits.intervalsPerCycle.upperBound)
    #expect(!viewModel.canAddInterval(toCycle: 0))
  }

  @Test("AC 2: field issues map to their rows and block saving")
  func issuesMapToRows() {
    let viewModel = makeViewModel()
    viewModel.addInterval(toCycle: 0)
    viewModel.hasCooldown = true
    viewModel.draft.name = ""
    viewModel.draft.cycles[0].intervals[1].duration = 0
    viewModel.draft.cycles[0].intervals[0].label = "  "
    viewModel.draft.cooldown?.duration = 0
    viewModel.draft.cycles[0].repeatCount = 100

    #expect(!viewModel.canSave)
    #expect(viewModel.message(for: .name) != nil)
    #expect(viewModel.message(for: .cycleCount(cycle: 0)) != nil)
    #expect(viewModel.isInvalid(.interval(.cycle(index: 0), .label)))
    #expect(!viewModel.isInvalid(.interval(.cycle(index: 0), .duration)))
    #expect(viewModel.isInvalid(.interval(.cycle(index: 1), .duration)))
    #expect(viewModel.message(for: .cycle(index: 1)) != nil)
    #expect(viewModel.message(for: .cooldown) != nil)
    #expect(viewModel.message(for: .warmup) == nil)
  }

  @Test("A valid draft has no captions and can save")
  func validDraftHasNoCaptions() {
    let viewModel = makeViewModel()

    #expect(viewModel.issues.isEmpty)
    #expect(viewModel.message(for: .cycleCount(cycle: 0)) == nil)
    #expect(viewModel.message(for: .cycle(index: 0)) == nil)
  }

  @Test("AC 2: cycle count 0 and 100 are invalid", arguments: [0, 100])
  func cycleCountOutOfRange(count: Int) {
    let viewModel = makeViewModel()

    viewModel.draft.cycles[0].repeatCount = count

    #expect(!viewModel.canSave)
    #expect(viewModel.isInvalid(.cycleCount(cycle: 0)))
  }

  @Test("Removing every interval flags the cycle")
  func emptyCycleIsFlagged() {
    let viewModel = makeViewModel()

    viewModel.removeInterval(id: viewModel.draft.cycles[0].intervals[0].id)

    #expect(viewModel.message(for: .cycleIntervals(cycle: 0)) != nil)
    #expect(!viewModel.canSave)
  }

  @Test("AC 1: the live total follows every relevant edit")
  func liveTotalUpdates() {
    let viewModel = makeViewModel()
    viewModel.draft.cycles[0].intervals[0].duration = 40
    viewModel.addInterval(toCycle: 0)
    viewModel.draft.cycles[0].intervals[1].duration = 20
    #expect(viewModel.totalDuration == 60)

    viewModel.draft.cycles[0].repeatCount = 8
    #expect(viewModel.totalDuration == 480)

    viewModel.hasWarmup = true
    viewModel.draft.warmup?.duration = 120
    #expect(viewModel.totalDuration == 600)

    viewModel.hasCooldown = true
    viewModel.draft.cooldown?.duration = 60
    #expect(viewModel.formattedTotal == "11:00")

    viewModel.hasWarmup = false
    #expect(viewModel.formattedTotal == "9:00")
  }

  @Test("Reorder keeps interval ids stable")
  func reorderKeepsIDs() {
    let viewModel = makeViewModel()
    viewModel.addInterval(toCycle: 0)
    viewModel.addInterval(toCycle: 0)
    let ids = viewModel.draft.cycles[0].intervals.map(\.id)

    viewModel.moveIntervals(inCycle: 0, from: IndexSet(integer: 0), to: 3)
    #expect(viewModel.draft.cycles[0].intervals.map(\.id) == [ids[1], ids[2], ids[0]])

    viewModel.moveIntervals(inCycle: 0, from: IndexSet(integer: 2), to: 0)
    #expect(viewModel.draft.cycles[0].intervals.map(\.id) == ids)

    viewModel.moveInterval(id: ids[2], by: -1)
    #expect(viewModel.draft.cycles[0].intervals.map(\.id) == [ids[0], ids[2], ids[1]])
  }

  @Test("Deleting an interval keeps the other ids")
  func deleteKeepsOtherIDs() {
    let viewModel = makeViewModel()
    viewModel.addInterval(toCycle: 0)
    viewModel.addInterval(toCycle: 0)
    let ids = viewModel.draft.cycles[0].intervals.map(\.id)

    viewModel.removeInterval(id: ids[1])

    #expect(viewModel.draft.cycles[0].intervals.map(\.id) == [ids[0], ids[2]])
  }

  @Test("Unsaved changes are detected and cleared by reverting")
  func unsavedChangesDetection() {
    let viewModel = makeViewModel()
    #expect(!viewModel.hasUnsavedChanges)

    viewModel.draft.name = "Changed"
    #expect(viewModel.hasUnsavedChanges)

    viewModel.draft.name = viewModel.original.name
    #expect(!viewModel.hasUnsavedChanges)
  }

  @Test("Editing a saved routine starts clean and keeps its id")
  func editingSavedRoutine() {
    let routine = RoutineSpec(
      name: "Mine", cycle: [IntervalSpec(label: "Go", duration: 10, cue: .speak)], cycleCount: 3)
    let viewModel = makeViewModel(routine: routine)

    #expect(!viewModel.isNew)
    #expect(!viewModel.hasUnsavedChanges)
    #expect(viewModel.draft.id == routine.id)
  }

  @Test("Save writes the draft when valid")
  func saveWritesDraft() {
    let store = EditorRecordingStore()
    let viewModel = makeViewModel(store: store)
    viewModel.draft.name = "Saved"

    #expect(viewModel.save())
    #expect(store.saved.map(\.name) == ["Saved"])
  }

  @Test("Save stores names and labels without surrounding whitespace")
  func saveTrimsText() {
    let store = EditorRecordingStore()
    let viewModel = makeViewModel(store: store)
    viewModel.draft.name = "  Morning  "
    viewModel.draft.cycles[0].intervals[0].label = " Work\n"

    viewModel.save()

    #expect(store.saved.first?.name == "Morning")
    #expect(store.saved.first?.cycles.first?.intervals.first?.label == "Work")
  }

  @Test("Save does nothing while invalid")
  func saveBlockedWhenInvalid() {
    let store = EditorRecordingStore()
    let viewModel = makeViewModel(store: store)
    viewModel.draft.name = ""

    #expect(!viewModel.save())
    #expect(store.saved.isEmpty)
  }

  @Test("A store failure is reported")
  func saveFailureReported() {
    let store = EditorRecordingStore()
    store.shouldFail = true
    let viewModel = makeViewModel(store: store)

    #expect(!viewModel.save())
    #expect(viewModel.hasSaveFailed)
  }

  @Test("Previewing a sound plays only that sound, and leaving tears down audio")
  func previewPlaysSound() {
    let player = RecordingCuePlayer()
    let viewModel = makeViewModel(player: player)

    viewModel.previewSound(.whistle)
    viewModel.endPreviewing()

    #expect(player.entries == ["sound:whistle:"])
    #expect(viewModel.lastPreviewedSound == .whistle)
  }

  @Test("Toggling warmup on gives it the first interval's cue")
  func warmupToggle() {
    let viewModel = makeViewModel()
    viewModel.draft.cycles[0].intervals[0].cue = .speak

    viewModel.hasWarmup = true

    #expect(viewModel.draft.warmup?.cue == .speak)
    viewModel.hasWarmup = false
    #expect(viewModel.draft.warmup == nil)
  }

  // MARK: Multiple cycles

  @Test("Add cycle appends one interval copying the last cue, repeating once")
  func addCycleDefaults() {
    let viewModel = makeViewModel()
    viewModel.draft.cycles[0].intervals[0].cue = .speak
    viewModel.addInterval(toCycle: 0)
    viewModel.draft.cycles[0].intervals[1].cue = .sound(.gong)

    viewModel.addCycle()

    #expect(viewModel.draft.cycles.count == 2)
    #expect(viewModel.draft.cycles[1].intervals.count == 1)
    #expect(viewModel.draft.cycles[1].intervals[0].cue == .sound(.gong))
    #expect(viewModel.draft.cycles[1].repeatCount == 1)
    #expect(viewModel.draft.cycles[1].name == nil)
    #expect(viewModel.canSave)
    #expect(viewModel.hasUnsavedChanges)
  }

  @Test("Adding cycles stops at the cycle limit")
  func addCycleStopsAtLimit() {
    let viewModel = makeViewModel()

    for _ in 0..<15 { viewModel.addCycle() }

    #expect(viewModel.draft.cycles.count == Limits.cyclesPerRoutine.upperBound)
    #expect(!viewModel.canAddCycle)
    #expect(viewModel.canSave)
  }

  @Test("The last cycle cannot be deleted")
  func lastCycleStays() {
    let viewModel = makeViewModel()
    #expect(!viewModel.canDeleteCycle)

    viewModel.removeCycle(id: viewModel.draft.cycles[0].id)

    #expect(viewModel.draft.cycles.count == 1)
  }

  @Test("Deleting a cycle keeps the other ids and adding then deleting is not a change")
  func deleteCycleKeepsOthers() {
    let viewModel = makeViewModel()
    viewModel.addCycle()
    viewModel.addCycle()
    let ids = viewModel.draft.cycles.map(\.id)

    viewModel.removeCycle(id: ids[1])
    #expect(viewModel.draft.cycles.map(\.id) == [ids[0], ids[2]])

    viewModel.removeCycle(id: ids[2])
    #expect(!viewModel.hasUnsavedChanges)
  }

  @Test("Moving a cycle keeps ids and clamps at the ends")
  func moveCycle() {
    let viewModel = makeViewModel()
    viewModel.addCycle()
    viewModel.addCycle()
    let ids = viewModel.draft.cycles.map(\.id)

    viewModel.moveCycle(id: ids[2], by: -1)
    #expect(viewModel.draft.cycles.map(\.id) == [ids[0], ids[2], ids[1]])

    viewModel.moveCycle(id: ids[0], by: 5)
    #expect(viewModel.draft.cycles.map(\.id) == [ids[2], ids[1], ids[0]])

    viewModel.moveCycle(id: ids[2], by: -1)
    #expect(viewModel.draft.cycles.map(\.id) == [ids[2], ids[1], ids[0]])
  }

  @Test("Duplicating a cycle inserts a copy with fresh ids after it")
  func duplicateCycle() {
    let viewModel = makeViewModel()
    viewModel.draft.cycles[0].name = "Sprints"
    viewModel.draft.cycles[0].repeatCount = 4
    viewModel.addCycle()
    let source = viewModel.draft.cycles[0]

    viewModel.duplicateCycle(id: source.id)

    #expect(viewModel.draft.cycles.count == 3)
    let copy = viewModel.draft.cycles[1]
    #expect(copy.id != source.id)
    #expect(copy.name == "Sprints")
    #expect(copy.repeatCount == 4)
    #expect(copy.intervals.map(\.label) == source.intervals.map(\.label))
    #expect(copy.intervals.map(\.id) != source.intervals.map(\.id))
  }

  @Test("Duplicating does nothing at the cycle limit")
  func duplicateStopsAtLimit() {
    let viewModel = makeViewModel()
    for _ in 0..<9 { viewModel.addCycle() }

    viewModel.duplicateCycle(id: viewModel.draft.cycles[0].id)

    #expect(viewModel.draft.cycles.count == 10)
  }

  @Test("Intervals are added, moved, and removed inside their own cycle")
  func intervalsStayInTheirCycle() {
    let viewModel = makeViewModel()
    viewModel.addCycle()
    viewModel.addInterval(toCycle: 1)
    viewModel.addInterval(toCycle: 1)
    let ids = viewModel.draft.cycles[1].intervals.map(\.id)
    let firstCycle = viewModel.draft.cycles[0]

    viewModel.moveInterval(id: ids[2], by: -2)
    #expect(viewModel.draft.cycles[1].intervals.map(\.id) == [ids[2], ids[0], ids[1]])

    viewModel.moveIntervals(inCycle: 1, from: IndexSet(integer: 0), to: 3)
    #expect(viewModel.draft.cycles[1].intervals.map(\.id) == [ids[0], ids[1], ids[2]])

    viewModel.removeInterval(id: ids[1])
    #expect(viewModel.draft.cycles[1].intervals.map(\.id) == [ids[0], ids[2]])
    #expect(viewModel.draft.cycles[0] == firstCycle)
  }

  @Test("Each cycle stops at the interval limit on its own")
  func intervalLimitIsPerCycle() {
    let viewModel = makeViewModel()
    viewModel.addCycle()

    for _ in 0..<30 { viewModel.addInterval(toCycle: 1) }

    #expect(viewModel.draft.cycles[1].intervals.count == Limits.intervalsPerCycle.upperBound)
    #expect(!viewModel.canAddInterval(toCycle: 1))
    #expect(viewModel.canAddInterval(toCycle: 0))
    #expect(!viewModel.canAddInterval(toCycle: 5))
  }

  @Test("AC 2: issues map to the cycle they belong to")
  func perCycleValidationMapping() {
    let viewModel = makeViewModel()
    viewModel.addCycle()
    viewModel.addCycle()
    viewModel.draft.cycles[1].repeatCount = 100
    viewModel.draft.cycles[1].name = String(repeating: "n", count: 31)
    viewModel.draft.cycles[2].intervals[0].duration = 0
    viewModel.draft.cycles[0].intervals.removeAll()

    #expect(!viewModel.canSave)
    #expect(viewModel.message(for: .cycleIntervals(cycle: 0)) != nil)
    #expect(viewModel.message(for: .cycleIntervals(cycle: 1)) == nil)
    #expect(viewModel.isInvalid(.cycleCount(cycle: 1)))
    #expect(!viewModel.isInvalid(.cycleCount(cycle: 0)))
    #expect(!viewModel.isInvalid(.cycleCount(cycle: 2)))
    #expect(viewModel.message(for: .cycleName(cycle: 1)) != nil)
    #expect(viewModel.isInvalid(.interval(.cycle(cycle: 2, index: 0), .duration)))
    #expect(viewModel.message(for: .cycle(cycle: 2, index: 0)) != nil)
    #expect(viewModel.message(for: .cycle(cycle: 1, index: 0)) == nil)
  }

  @Test("AC 1: the live total sums every cycle times its repeat count")
  func liveTotalAcrossCycles() {
    let viewModel = makeViewModel()
    viewModel.draft.cycles[0].intervals[0].duration = 30
    viewModel.addInterval(toCycle: 0)
    viewModel.draft.cycles[0].intervals[1].duration = 30
    viewModel.draft.cycles[0].repeatCount = 5
    #expect(viewModel.formattedTotal == "5:00")

    viewModel.addCycle()
    viewModel.draft.cycles[1].intervals[0].duration = 45
    viewModel.draft.cycles[1].repeatCount = 2
    #expect(viewModel.totalDuration == 300 + 90)

    viewModel.hasCooldown = true
    viewModel.draft.cooldown?.duration = 60
    #expect(viewModel.formattedTotal == "7:30")

    viewModel.removeCycle(id: viewModel.draft.cycles[1].id)
    #expect(viewModel.formattedTotal == "6:00")
  }

  @Test("The cycle caption states repeats, round time, and cycle total")
  func cycleSummaryCaption() {
    let viewModel = makeViewModel()
    viewModel.draft.cycles[0].intervals[0].duration = 30
    viewModel.addInterval(toCycle: 0)
    viewModel.draft.cycles[0].intervals[1].duration = 30
    viewModel.draft.cycles[0].repeatCount = 5

    #expect(viewModel.summary(ofCycle: 0) == "Repeats 5 times, 1:00 each, 5:00 total")

    viewModel.draft.cycles[0].repeatCount = 1
    #expect(viewModel.summary(ofCycle: 0) == "Runs once, 1:00")
  }

  @Test("A cycle title is its trimmed name or its position")
  func cycleTitles() {
    let viewModel = makeViewModel()
    viewModel.addCycle()
    viewModel.draft.cycles[1].name = "  Sprints "

    #expect(viewModel.title(ofCycle: 0) == "Cycle 1")
    #expect(viewModel.title(ofCycle: 1) == "Sprints")

    viewModel.draft.cycles[1].name = "   "
    #expect(viewModel.title(ofCycle: 1) == "Cycle 2")
  }

  @Test("Editing a cycle or reordering cycles counts as an unsaved change")
  func cycleEditsAreUnsavedChanges() {
    let viewModel = makeViewModel(
      routine: RoutineSpec(
        name: "Two",
        cycles: [
          CycleSpec(
            intervals: [IntervalSpec(label: "A", duration: 10, cue: .speak)], repeatCount: 1),
          CycleSpec(
            intervals: [IntervalSpec(label: "B", duration: 10, cue: .speak)], repeatCount: 1),
        ]))
    #expect(!viewModel.hasUnsavedChanges)

    viewModel.moveCycle(id: viewModel.draft.cycles[0].id, by: 1)
    #expect(viewModel.hasUnsavedChanges)

    viewModel.moveCycle(id: viewModel.draft.cycles[0].id, by: 1)
    #expect(!viewModel.hasUnsavedChanges)

    viewModel.draft.cycles[1].repeatCount = 2
    #expect(viewModel.hasUnsavedChanges)
  }

  @Test("Save stores every cycle in order and drops blank cycle names")
  func saveWritesAllCycles() {
    let store = EditorRecordingStore()
    let viewModel = makeViewModel(store: store)
    viewModel.draft.cycles[0].name = " Warm "
    viewModel.addCycle()
    viewModel.draft.cycles[1].name = "   "
    viewModel.draft.cycles[1].intervals[0].label = " Cool "

    #expect(viewModel.save())

    let saved = store.saved[0].cycles
    #expect(saved.count == 2)
    #expect(saved[0].name == "Warm")
    #expect(saved[1].name == nil)
    #expect(saved[1].intervals[0].label == "Cool")
  }
}
