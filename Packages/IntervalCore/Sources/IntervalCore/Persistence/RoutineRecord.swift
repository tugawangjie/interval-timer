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
  /// Cycle repetitions.
  public var cycleCount: Int
  /// Increases with every save, so the highest value is the most recently saved routine.
  public var savedOrder: Int
  /// All intervals in no guaranteed order; ``IntervalRecord/roleRaw`` and
  /// ``IntervalRecord/sortIndex`` give each one its place.
  ///
  /// A single relationship is used because several relationships to the same type crash
  /// fetches in SwiftData.
  @Relationship(deleteRule: .cascade, inverse: \IntervalRecord.routine)
  public var intervals: [IntervalRecord] = []

  /// Creates a record holding the given routine.
  public init(_ spec: RoutineSpec, savedOrder: Int) {
    self.id = spec.id
    self.name = spec.name
    self.cycleCount = spec.cycleCount
    self.savedOrder = savedOrder
    self.intervals = Self.makeIntervals(spec)
  }

  private static func makeIntervals(_ spec: RoutineSpec) -> [IntervalRecord] {
    let warmup = spec.warmup.map { IntervalRecord($0, role: .warmup, sortIndex: 0) }
    let cycle = spec.cycle.enumerated().map { IntervalRecord($1, role: .cycle, sortIndex: $0) }
    let cooldown = spec.cooldown.map { IntervalRecord($0, role: .cooldown, sortIndex: 0) }
    return [warmup].compactMap { $0 } + cycle + [cooldown].compactMap { $0 }
  }

  /// The value form of this record, with cycle intervals in saved order.
  public var spec: RoutineSpec {
    func first(_ role: IntervalRecord.Role) -> IntervalSpec? {
      intervals.first { $0.roleRaw == role.rawValue }?.spec
    }
    return RoutineSpec(
      id: id,
      name: name,
      warmup: first(.warmup),
      cycle: intervals.filter { $0.roleRaw == IntervalRecord.Role.cycle.rawValue }
        .sorted { $0.sortIndex < $1.sortIndex }.map(\.spec),
      cycleCount: cycleCount,
      cooldown: first(.cooldown)
    )
  }

  /// Overwrites this record's content with the spec and marks it as saved at `savedOrder`.
  ///
  /// Replaced interval records are deleted from `context` so none are orphaned.
  public func apply(_ spec: RoutineSpec, savedOrder: Int, in context: ModelContext) {
    for old in intervals { context.delete(old) }
    name = spec.name
    cycleCount = spec.cycleCount
    self.savedOrder = savedOrder
    intervals = Self.makeIntervals(spec)
  }
}
