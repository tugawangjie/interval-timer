//
//  LibraryViewModelTests.swift
//  IntervalTimerTests
//
//  Purpose: Checks library ordering, duplicate, delete, and empty state flags with a fake store.
//  Owner: T10 Library feature
//  Depends on: LibraryViewModel, FakeRoutineStore
//  Must not import: n/a
//

import Foundation
import IntervalCore
import Testing

@testable import IntervalTimer

@MainActor
struct LibraryViewModelTests {
  @Test("Rows keep the store order, most recently edited first")
  func rowsFollowStoreOrder() {
    let store = FakeRoutineStore(routines: [.named("Newest"), .named("Middle"), .named("Oldest")])
    let model = LibraryViewModel(store: store)

    #expect(model.rows.map(\.name) == ["Newest", "Middle", "Oldest"])
  }

  @Test("A routine saved after loading moves to the top after reload")
  func savedRoutineMovesToTop() throws {
    let store = FakeRoutineStore(routines: [.named("A"), .named("B")])
    let model = LibraryViewModel(store: store)

    try store.save(model.routines[1])
    model.reload()

    #expect(model.rows.map(\.name) == ["B", "A"])
  }

  @Test("Row totals use the shared duration format")
  func rowTotalIsFormatted() {
    let model = LibraryViewModel(store: FakeRoutineStore(routines: [.named("A", seconds: 660)]))

    #expect(model.rows.first?.total == "11:00")
  }

  @Test("An empty store sets the empty flag")
  func emptyStoreIsEmpty() {
    let model = LibraryViewModel(store: FakeRoutineStore(routines: []))

    #expect(model.isEmpty)
    #expect(model.rows.isEmpty)
  }

  @Test("A non-empty store clears the empty flag")
  func nonEmptyStoreIsNotEmpty() {
    let model = LibraryViewModel(store: FakeRoutineStore(routines: [.named("A")]))

    #expect(!model.isEmpty)
  }

  @Test("Duplicate adds a copy at the top of the list")
  func duplicateAddsCopyFirst() {
    let original = RoutineSpec.named("Run")
    let model = LibraryViewModel(store: FakeRoutineStore(routines: [original]))

    model.duplicate(id: original.id)

    #expect(model.rows.map(\.name) == ["Run copy", "Run"])
  }

  @Test("Duplicate of an unknown id reports an error and keeps the list")
  func duplicateUnknownIdReportsError() {
    let model = LibraryViewModel(store: FakeRoutineStore(routines: [.named("Run")]))

    model.duplicate(id: UUID())

    #expect(model.errorMessage != nil)
    #expect(model.rows.map(\.name) == ["Run"])
  }

  @Test("Requesting a delete does not remove the routine")
  func requestDeleteKeepsRoutine() {
    let routine = RoutineSpec.named("Run")
    let model = LibraryViewModel(store: FakeRoutineStore(routines: [routine]))

    model.requestDelete(id: routine.id)

    #expect(model.pendingDelete?.id == routine.id)
    #expect(model.rows.count == 1)
  }

  @Test("Cancelling a delete keeps the routine and clears the request")
  func cancelDeleteKeepsRoutine() {
    let routine = RoutineSpec.named("Run")
    let model = LibraryViewModel(store: FakeRoutineStore(routines: [routine]))

    model.requestDelete(id: routine.id)
    model.cancelDelete()

    #expect(model.pendingDelete == nil)
    #expect(model.rows.count == 1)
  }

  @Test("Confirming a delete removes the routine and shows the empty state")
  func confirmDeleteRemovesRoutine() {
    let routine = RoutineSpec.named("Run")
    let model = LibraryViewModel(store: FakeRoutineStore(routines: [routine]))

    model.requestDelete(id: routine.id)
    model.confirmDelete()

    #expect(model.isEmpty)
    #expect(model.pendingDelete == nil)
  }

  @Test("Confirming without a request deletes nothing")
  func confirmWithoutRequestDoesNothing() {
    let model = LibraryViewModel(store: FakeRoutineStore(routines: [.named("Run")]))

    model.confirmDelete()

    #expect(model.rows.count == 1)
  }
}

extension RoutineSpec {
  /// A routine with one interval of the given length, for library tests.
  fileprivate static func named(_ name: String, seconds: Int = 30) -> RoutineSpec {
    RoutineSpec(
      name: name,
      cycle: [IntervalSpec(label: "Work", duration: seconds, cue: .speak)],
      cycleCount: 1)
  }
}

/// In-memory ``RoutineStoring`` that keeps most recently saved first, like the real store.
@MainActor
final class FakeRoutineStore: RoutineStoring {
  private var routines: [RoutineSpec]

  init(routines: [RoutineSpec]) { self.routines = routines }

  func all() throws -> [RoutineSpec] { routines }

  func save(_ routine: RoutineSpec) throws {
    routines.removeAll { $0.id == routine.id }
    routines.insert(routine, at: 0)
  }

  func duplicate(id: UUID) throws -> RoutineSpec {
    guard let source = routines.first(where: { $0.id == id }) else {
      throw RoutineStoreError.notFound(id)
    }
    var copy = source
    copy.id = UUID()
    copy.name = String("\(source.name) copy".prefix(Limits.labelLength.upperBound))
    routines.insert(copy, at: 0)
    return copy
  }

  func delete(id: UUID) throws { routines.removeAll { $0.id == id } }
}
