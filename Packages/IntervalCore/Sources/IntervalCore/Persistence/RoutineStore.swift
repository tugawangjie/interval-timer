//
//  RoutineStore.swift
//  IntervalCore
//
//  Purpose: SwiftData-backed implementation of RoutineStoring.
//  Owner: T07 Persistence and sample seeding (plan.md 4.5)
//  Depends on: RoutineStoring, RoutineRecord
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation
import SwiftData

/// Stores routines in SwiftData and owns the most-recently-saved-first ordering.
@MainActor
public final class RoutineStore: RoutineStoring {
  /// Kept so the container outlives the context; a context traps once its container is gone.
  private let container: ModelContainer
  private let context: ModelContext

  /// Creates a store that uses the container's main context.
  public init(container: ModelContainer) {
    self.container = container
    self.context = container.mainContext
  }

  /// Returns every saved routine, most recently saved first.
  public func all() throws -> [RoutineSpec] {
    let descriptor = FetchDescriptor<RoutineRecord>(sortBy: [
      SortDescriptor(\.savedOrder, order: .reverse)
    ])
    return try context.fetch(descriptor).map(\.spec)
  }

  /// Inserts or replaces the routine and moves it to the front.
  public func save(_ routine: RoutineSpec) throws {
    let order = try nextSavedOrder()
    if let existing = try record(id: routine.id) {
      existing.apply(routine, savedOrder: order, in: context)
    } else {
      context.insert(RoutineRecord(routine, savedOrder: order))
    }
    try context.save()
  }

  /// Copies the routine under a new id and returns the copy.
  public func duplicate(id: UUID) throws -> RoutineSpec {
    guard let source = try record(id: id)?.spec else { throw RoutineStoreError.notFound(id) }
    var copy = source
    copy.id = UUID()
    copy.name = String("\(source.name) copy".prefix(Limits.labelLength.upperBound))
    copy.warmup?.id = UUID()
    copy.cooldown?.id = UUID()
    copy.cycles = copy.cycles.map { cycle in
      CycleSpec(
        name: cycle.name,
        intervals: cycle.intervals.map {
          IntervalSpec(label: $0.label, duration: $0.duration, cue: $0.cue)
        },
        repeatCount: cycle.repeatCount)
    }
    try save(copy)
    return copy
  }

  /// Removes the routine and its intervals.
  public func delete(id: UUID) throws {
    guard let existing = try record(id: id) else { return }
    context.delete(existing)
    try context.save()
  }

  private func record(id: UUID) throws -> RoutineRecord? {
    var descriptor = FetchDescriptor<RoutineRecord>(predicate: #Predicate { $0.id == id })
    descriptor.fetchLimit = 1
    return try context.fetch(descriptor).first
  }

  private func nextSavedOrder() throws -> Int {
    var descriptor = FetchDescriptor<RoutineRecord>(
      sortBy: [SortDescriptor(\.savedOrder, order: .reverse)])
    descriptor.fetchLimit = 1
    return (try context.fetch(descriptor).first?.savedOrder ?? 0) + 1
  }
}
