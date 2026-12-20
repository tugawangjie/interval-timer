//
//  RoutineRecord.swift
//  IntervalCore
//
//  Purpose: SwiftData record for a routine and its intervals, with mapping to RoutineSpec.
//  Owner: T07 Persistence and sample seeding (plan.md 4.5)
//  Depends on: RoutineSpec, IntervalRecord
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation
import SwiftData

/// The stored form of a ``RoutineSpec``.
///
/// Only the persistence layer touches this type; views and the editor use ``RoutineSpec``.
@Model
public final class RoutineRecord {
  /// Identity copied from ``RoutineSpec/id``.
  @Attribute(.unique) public var id: UUID
  /// Display name.
  public var name: String
  /// Repeat count of cycle 0.
  ///
  /// Kept from the single-cycle schema and always written equal to the first cycle's repeat
  /// count, so a store written before multiple cycles reads back as one cycle with no
  /// conversion (ADR 0002). Repeat counts of later cycles live in ``cycleMetaData``.
  public var cycleCount: Int
  /// JSON-encoded ``CycleMeta`` array, one entry per cycle in order, or `nil` for a routine
  /// saved before multiple cycles existed. `nil` reads back as a single cycle whose repeat count
  /// is ``cycleCount``. Optional so adding it is a lightweight migration.
  public var cycleMetaData: Data?
  /// Increases with every save, so the highest value is the most recently saved routine.
  public var savedOrder: Int
  /// All intervals in no guaranteed order; ``IntervalRecord/roleRaw``,
  /// ``IntervalRecord/cycleIndex`` and ``IntervalRecord/sortIndex`` give each one its place.
  ///
  /// A single relationship is used because several relationships to the same type crash
  /// fetches in SwiftData.
  @Relationship(deleteRule: .cascade, inverse: \IntervalRecord.routine)
  public var intervals: [IntervalRecord] = []

  /// Per-cycle data that is not an interval: identity, name, and repeat count.
  struct CycleMeta: Codable, Equatable {
    var id: UUID
    var name: String?
    var repeatCount: Int
  }

  /// Creates a record holding the given routine.
  public init(_ spec: RoutineSpec, savedOrder: Int) {
    self.id = spec.id
    self.name = spec.name
    self.cycleCount = spec.cycleCount
    self.cycleMetaData = Self.encodeMeta(spec)
    self.savedOrder = savedOrder
    self.intervals = Self.makeIntervals(spec)
  }

  private static func encodeMeta(_ spec: RoutineSpec) -> Data? {
    let metas = spec.cycles.map { CycleMeta(id: $0.id, name: $0.name, repeatCount: $0.repeatCount) }
    return try? JSONEncoder().encode(metas)
  }

  private static func makeIntervals(_ spec: RoutineSpec) -> [IntervalRecord] {
    let warmup = spec.warmup.map { IntervalRecord($0, role: .warmup, sortIndex: 0) }
    let cycles = spec.cycles.enumerated().flatMap { cycleIndex, cycle in
      cycle.intervals.enumerated().map {
        IntervalRecord($1, role: .cycle, sortIndex: $0, cycleIndex: cycleIndex)
      }
    }
    let cooldown = spec.cooldown.map { IntervalRecord($0, role: .cooldown, sortIndex: 0) }
    return [warmup].compactMap { $0 } + cycles + [cooldown].compactMap { $0 }
  }

  /// The cycle metadata in order. Falls back to one cycle for a record that has none.
  ///
  /// Cycle 0 of a pre-migration record reuses the routine id as its cycle id, so the id is
  /// stable across loads.
  private var cycleMetas: [CycleMeta] {
    if let data = cycleMetaData,
      let metas = try? JSONDecoder().decode([CycleMeta].self, from: data),
      !metas.isEmpty
    {
      return metas
    }
    return [CycleMeta(id: id, name: nil, repeatCount: cycleCount)]
  }

  /// The value form of this record, with cycles and their intervals in saved order.
  public var spec: RoutineSpec {
    func first(_ role: IntervalRecord.Role) -> IntervalSpec? {
      intervals.first { $0.roleRaw == role.rawValue }?.spec
    }
    let cycleRecords = intervals.filter { $0.roleRaw == IntervalRecord.Role.cycle.rawValue }
    let cycles = cycleMetas.enumerated().map { index, meta in
      CycleSpec(
        id: meta.id, name: meta.name,
        intervals: cycleRecords.filter { $0.cycleIndex == index }
          .sorted { $0.sortIndex < $1.sortIndex }.map(\.spec),
        repeatCount: meta.repeatCount)
    }
    return RoutineSpec(
      id: id, name: name, warmup: first(.warmup), cycles: cycles, cooldown: first(.cooldown))
  }

  /// Overwrites this record's content with the spec and marks it as saved at `savedOrder`.
  ///
  /// Replaced interval records are deleted from `context` so none are orphaned.
  public func apply(_ spec: RoutineSpec, savedOrder: Int, in context: ModelContext) {
    for old in intervals { context.delete(old) }
    name = spec.name
    cycleCount = spec.cycleCount
    cycleMetaData = Self.encodeMeta(spec)
    self.savedOrder = savedOrder
    intervals = Self.makeIntervals(spec)
  }
}
