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
    #expect(viewModel.draft.cycle.count == 1)
    #expect(viewModel.draft.cycleCount == 1)
    #expect(viewModel.draft.warmup == nil)
    #expect(viewModel.draft.cooldown == nil)
    #expect(viewModel.canSave)
    #expect(!viewModel.hasUnsavedChanges)
  }

  @Test("A new interval copies the previous interval's cue")
  func newIntervalCopiesCue() {
    let viewModel = makeViewModel()
    viewModel.draft.cycle[0].cue = .speak

    viewModel.addInterval()
    viewModel.draft.cycle[1].cue = .sound(.gong)
    viewModel.addInterval()

    #expect(viewModel.draft.cycle[2].cue == .sound(.gong))
  }

  @Test("Adding stops at the interval limit")
  func addStopsAtLimit() {
    let viewModel = makeViewModel()

    for _ in 0..<30 { viewModel.addInterval() }

    #expect(viewModel.draft.cycle.count == Limits.intervalsPerCycle.upperBound)
    #expect(!viewModel.canAddInterval)
  }

  @Test("AC 2: field issues map to their rows and block saving")
  func issuesMapToRows() {
    let viewModel = makeViewModel()
    viewModel.addInterval()
    viewModel.hasCooldown = true
    viewModel.draft.name = ""
    viewModel.draft.cycle[1].duration = 0
    viewModel.draft.cycle[0].label = "  "
    viewModel.draft.cooldown?.duration = 0
    viewModel.draft.cycleCount = 100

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

    viewModel.draft.cycleCount = count

    #expect(!viewModel.canSave)
    #expect(viewModel.isInvalid(.cycleCount(cycle: 0)))
  }

  @Test("Removing every interval flags the cycle")
  func emptyCycleIsFlagged() {
    let viewModel = makeViewModel()

    viewModel.removeInterval(id: viewModel.draft.cycle[0].id)

    #expect(viewModel.message(for: .cycleIntervals(cycle: 0)) != nil)
    #expect(!viewModel.canSave)
  }

  @Test("AC 1: the live total follows every relevant edit")
  func liveTotalUpdates() {
    let viewModel = makeViewModel()
    viewModel.draft.cycle[0].duration = 40
    viewModel.addInterval()
    viewModel.draft.cycle[1].duration = 20
    #expect(viewModel.totalDuration == 60)

    viewModel.draft.cycleCount = 8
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
    viewModel.addInterval()
    viewModel.addInterval()
    let ids = viewModel.draft.cycle.map(\.id)

    viewModel.moveIntervals(from: IndexSet(integer: 0), to: 3)
    #expect(viewModel.draft.cycle.map(\.id) == [ids[1], ids[2], ids[0]])

    viewModel.moveIntervals(from: IndexSet(integer: 2), to: 0)
    #expect(viewModel.draft.cycle.map(\.id) == ids)

    viewModel.moveInterval(id: ids[2], by: -1)
    #expect(viewModel.draft.cycle.map(\.id) == [ids[0], ids[2], ids[1]])
  }

  @Test("Deleting an interval keeps the other ids")
  func deleteKeepsOtherIDs() {
    let viewModel = makeViewModel()
    viewModel.addInterval()
    viewModel.addInterval()
    let ids = viewModel.draft.cycle.map(\.id)

    viewModel.removeInterval(id: ids[1])

    #expect(viewModel.draft.cycle.map(\.id) == [ids[0], ids[2]])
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
    viewModel.draft.cycle[0].label = " Work\n"

    viewModel.save()

    #expect(store.saved.first?.name == "Morning")
    #expect(store.saved.first?.cycle.first?.label == "Work")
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
    viewModel.draft.cycle[0].cue = .speak

    viewModel.hasWarmup = true

    #expect(viewModel.draft.warmup?.cue == .speak)
    viewModel.hasWarmup = false
    #expect(viewModel.draft.warmup == nil)
  }
}
