//
//  LibraryViewModel.swift
//  IntervalTimer
//
//  Purpose: Holds the routine list and the duplicate and delete flows of the library.
//  Owner: T10 Library feature (plan.md 4.8)
//  Depends on: RoutineStoring, RoutineSpec, DurationFormatter
//  Must not import: SwiftUI
//

import Foundation
import IntervalCore
import Observation

/// State and actions of the library screen.
///
/// Rows follow the store order, which is most recently edited first (plan default).
@MainActor
@Observable
final class LibraryViewModel {
  /// One displayed routine.
  struct Row: Equatable, Identifiable {
    /// The routine id.
    let id: UUID
    /// The routine name.
    let name: String
    /// The formatted total duration, for example `11:00`.
    let total: String
    /// A short structure line such as `2 cycles`, or `nil` for a single-cycle routine.
    let structure: String?
  }

  /// Saved routines, most recently edited first.
  private(set) var routines: [RoutineSpec] = []
  /// The routine awaiting delete confirmation, if any.
  private(set) var pendingDelete: RoutineSpec?
  /// A store error to show to the user, if any.
  var errorMessage: String?

  private let store: any RoutineStoring

  /// Creates a view model over a store and loads the routines.
  init(store: any RoutineStoring) {
    self.store = store
    reload()
  }

  /// Rows for the list.
  var rows: [Row] {
    routines.map {
      Row(
        id: $0.id, name: $0.name, total: DurationFormatter.string(from: $0.totalDuration),
        structure: LibraryStrings.structure(cycleCount: $0.cycles.count))
    }
  }

  /// Whether the empty state should be shown.
  var isEmpty: Bool { routines.isEmpty }

  /// The routine with this id, if it is in the list.
  func routine(id: UUID) -> RoutineSpec? { routines.first { $0.id == id } }

  /// Reloads the routines from the store, for example after the editor saved.
  func reload() {
    perform { routines = try store.all() }
  }

  /// Copies a routine and reloads, so the copy appears in the list.
  func duplicate(id: UUID) {
    perform {
      _ = try store.duplicate(id: id)
      routines = try store.all()
    }
  }

  /// Asks for delete confirmation for a routine. Does nothing when the id is unknown.
  func requestDelete(id: UUID) {
    pendingDelete = routine(id: id)
  }

  /// Dismisses the delete confirmation and keeps the routine.
  func cancelDelete() {
    pendingDelete = nil
  }

  /// Deletes the routine awaiting confirmation and reloads.
  func confirmDelete() {
    guard let routine = pendingDelete else { return }
    pendingDelete = nil
    perform {
      try store.delete(id: routine.id)
      routines = try store.all()
    }
  }

  private func perform(_ work: () throws -> Void) {
    do {
      try work()
    } catch {
      errorMessage = String(describing: error)
    }
  }
}
