//
//  StubRoutineStore.swift
//  IntervalTimer
//
//  Purpose: Placeholder routine store that holds nothing until RoutineStore lands.
//  Owner: T02 Contracts (plan.md 4.9); replaced by T07
//  Depends on: RoutineStoring
//  Must not import: n/a
//

import Foundation
import IntervalCore

/// A ``RoutineStoring`` with no storage. Placeholder until T07.
@MainActor
final class StubRoutineStore: RoutineStoring {
  /// Always empty.
  func all() throws -> [RoutineSpec] { [] }
  /// Discards the routine.
  func save(_ routine: RoutineSpec) throws {}
  /// Always throws, because nothing is ever saved.
  func duplicate(id: UUID) throws -> RoutineSpec { throw RoutineStoreError.notFound(id) }
  /// Does nothing.
  func delete(id: UUID) throws {}
}
