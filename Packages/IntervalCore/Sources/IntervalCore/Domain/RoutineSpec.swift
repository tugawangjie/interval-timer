//
//  RoutineSpec.swift
//  IntervalCore
//
//  Purpose: Value type for a whole routine, used by the editor, library, and engine.
//  Owner: T02 Contracts (plan.md 4.2)
//  Depends on: IntervalSpec
//  Must not import: UIKit, SwiftUI, AVFoundation
//

import Foundation

/// A saved or in-progress workout routine.
///
/// Execution order (Spec: Domain model): warmup once, then ``cycle`` repeated ``cycleCount``
/// times, then cooldown once. Values are drafts and may be invalid until checked by
/// ``Validation``.
/// - Note: `totalDuration` is added by task T03 and excludes the get-ready countdown.
public struct RoutineSpec: Codable, Hashable, Sendable, Identifiable {
  /// Stable identity used to find the routine in the store.
  public var id: UUID
  /// Display name. Same 1-30 character rule as labels (see ``Limits/labelLength``).
  public var name: String
  /// Optional interval run once before the cycle. `nil` means no warmup.
  public var warmup: IntervalSpec?
  /// Ordered intervals repeated each round. Valid count is ``Limits/intervalsPerCycle``.
  public var cycle: [IntervalSpec]
  /// How many times the cycle repeats. Valid range is ``Limits/cycleCount``.
  public var cycleCount: Int
  /// Optional interval run once after the last round. `nil` means no cooldown.
  public var cooldown: IntervalSpec?

  /// Creates a routine. A new random `id` is used when none is given.
  public init(
    id: UUID = UUID(),
    name: String,
    warmup: IntervalSpec? = nil,
    cycle: [IntervalSpec],
    cycleCount: Int,
    cooldown: IntervalSpec? = nil
  ) {
    self.id = id
    self.name = name
    self.warmup = warmup
    self.cycle = cycle
    self.cycleCount = cycleCount
    self.cooldown = cooldown
  }
}
